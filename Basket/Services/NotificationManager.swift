import FirebaseAuth
import FirebaseFirestore
import FirebaseMessaging
import Observation
import UIKit
import UserNotifications

/// Push notifications: permission, FCM token on the user record, actionable categories,
/// and what happens when a notification or one of its buttons is tapped (US-7, US-19).
@MainActor
@Observable
final class NotificationManager: NSObject {
    static let shared = NotificationManager()

    enum Category {
        static let added = "ITEM_ADDED"
        static let bought = "ITEM_BOUGHT"
        static let grouped = "ITEMS_GROUPED"
        static let restock = "RESTOCK"
    }

    enum Action {
        static let markBought = "MARK_BOUGHT"
        static let undo = "UNDO"
        static let openList = "OPEN_LIST"
        static let addItem = "ADD_ITEM"
        static let snooze = "SNOOZE"
    }

    private(set) var status: UNAuthorizationStatus = .notDetermined
    /// A list to open, from a tapped notification or a widget link. ListsView consumes it.
    var pendingListId: String?

    @ObservationIgnored private var fcmToken: String?
    @ObservationIgnored private var savedFor: String?
    @ObservationIgnored private static let askedKey = "notificationsExplained"

    var shouldExplain: Bool {
        status == .notDetermined && !UserDefaults.standard.bool(forKey: Self.askedKey)
    }

    // MARK: - Setup

    func configure() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.setNotificationCategories(Self.categories)
        if FirebaseBootstrap.backend == .live {
            Messaging.messaging().delegate = self
        }
        Task { await refreshStatus() }
    }

    private static var categories: Set<UNNotificationCategory> {
        let open = UNNotificationAction(identifier: Action.openList, title: String(localized: "Open list"),
                                        options: [.foreground])
        let add = UNTextInputNotificationAction(identifier: Action.addItem, title: String(localized: "Add item"),
                                                options: [], textInputButtonTitle: String(localized: "Add"),
                                                textInputPlaceholder: String(localized: "e.g. Bread"))
        let markBought = UNNotificationAction(identifier: Action.markBought, title: String(localized: "Mark bought"))
        let undo = UNNotificationAction(identifier: Action.undo, title: String(localized: "Undo"))
        let snooze = UNNotificationAction(identifier: Action.snooze, title: String(localized: "Snooze 2 days"))
        return [
            UNNotificationCategory(identifier: Category.added, actions: [markBought, open, add], intentIdentifiers: []),
            UNNotificationCategory(identifier: Category.bought, actions: [undo, open, add], intentIdentifiers: []),
            UNNotificationCategory(identifier: Category.grouped, actions: [open, add], intentIdentifiers: []),
            UNNotificationCategory(identifier: Category.restock, actions: [open, snooze], intentIdentifiers: []),
        ]
    }

    func refreshStatus() async {
        status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        if status == .authorized || status == .provisional {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }

    /// Asked only after household setup, after a one-line explanation (App Store checklist).
    func requestPermission() async {
        UserDefaults.standard.set(true, forKey: Self.askedKey)
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        await refreshStatus()
    }

    func dismissExplanation() {
        UserDefaults.standard.set(true, forKey: Self.askedKey)
    }

    func didRegister(deviceToken: Data) {
        guard FirebaseBootstrap.backend == .live else { return }
        Messaging.messaging().apnsToken = deviceToken
    }

    // MARK: - Token on the user record

    /// Call when the signed-in user changes; stores this phone's FCM token on their record.
    func userChanged(uid: String?) {
        guard let uid, let fcmToken, savedFor != "\(uid)|\(fcmToken)" else { return }
        savedFor = "\(uid)|\(fcmToken)"
        Firestore.firestore().document("users/\(uid)")
            .updateData(["fcmTokens": FieldValue.arrayUnion([fcmToken])])
    }

    /// Before signing out, so the old account stops getting this phone's notifications.
    func forget(uid: String) {
        guard let fcmToken else { return }
        Firestore.firestore().document("users/\(uid)")
            .updateData(["fcmTokens": FieldValue.arrayRemove([fcmToken])])
        savedFor = nil
    }

    fileprivate func tokenRefreshed(_ token: String) {
        fcmToken = token
        userChanged(uid: Auth.auth().currentUser?.uid)
    }

    // MARK: - Responding to taps

    fileprivate func handle(action: String, text: String?, info: [String: String]) async {
        guard let householdId = info["householdId"], let listId = info["listId"] else { return }
        let itemId = info["itemId"] ?? ""
        do {
            switch action {
            case Action.markBought where !itemId.isEmpty:
                try await ItemActions.markBought(householdId: householdId, listId: listId, itemId: itemId)
            case Action.undo where !itemId.isEmpty:
                try await ItemActions.undoBought(householdId: householdId, listId: listId, itemId: itemId)
            case Action.addItem:
                try await ItemActions.add(name: text ?? "", householdId: householdId, listId: listId)
            case Action.snooze:
                try await ItemActions.snoozeRestocked(householdId: householdId, listId: listId)
            default:
                pendingListId = listId
            }
        } catch {
            // Offline: the write stays queued in Firestore's cache and syncs on next launch.
        }
    }
}

extension NotificationManager: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let userInfo = response.notification.request.content.userInfo
        var info: [String: String] = [:]
        for (key, value) in userInfo {
            if let key = key as? String, let value = value as? String { info[key] = value }
        }
        let action = response.actionIdentifier
        let text = (response as? UNTextInputNotificationResponse)?.userText
        await handle(action: action, text: text, info: info)
    }
}

extension NotificationManager: MessagingDelegate {
    nonisolated func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let fcmToken else { return }
        Task { @MainActor in NotificationManager.shared.tokenRefreshed(fcmToken) }
    }
}
