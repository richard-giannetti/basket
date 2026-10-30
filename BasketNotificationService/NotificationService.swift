import OSLog
import UserNotifications
import WidgetKit

/// Runs for every push (mutable-content): updates the widget's snapshot so the home-screen
/// widget reflects the partner's change even when the app is closed (US-20).
final class NotificationService: UNNotificationServiceExtension {
    override func didReceive(_ request: UNNotificationRequest,
                             withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void) {
        let info = request.content.userInfo
        if let listId = info["listId"] as? String, let action = info["action"] as? String {
            let itemId = info["itemId"] as? String ?? ""
            switch action {
            case "added" where !itemId.isEmpty:
                let item = WidgetSnapshot.Item(id: itemId, name: info["itemName"] as? String ?? "",
                                               emoji: info["emoji"] as? String ?? "🛒")
                SnapshotStore.update { $0.addItem(item, to: listId) }
            case "bought" where !itemId.isEmpty:
                SnapshotStore.update { $0.removeItem(itemId, from: listId) }
            default:
                break
            }
            WidgetCenter.shared.reloadAllTimelines()
            Logger(subsystem: "com.richardgiannetti.basket", category: "push")
                .info("Widget snapshot updated from push: \(action, privacy: .public)")
        }
        contentHandler(request.content)
    }
}
