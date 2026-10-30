import FirebaseAuth
import FirebaseCore
import Foundation
import WidgetKit

/// Keeps the widget snapshot and shared sign-in up to date, and sends widget taps that were
/// made offline.
@MainActor
enum WidgetSync {
    private static var lastWritten: WidgetSnapshot?

    static func write(householdId: String, lists: [ShoppingList], counts: [String: Int],
                      items: [String: [WidgetSnapshot.Item]]) {
        let snapshot = WidgetSnapshot(
            householdId: householdId,
            lists: lists.map {
                .init(id: $0.id, name: $0.name, colorHex: $0.colorHex, iconSymbol: $0.iconSymbol,
                      unboughtCount: counts[$0.id] ?? 0, items: items[$0.id] ?? [])
            },
            updatedAt: .now)
        var comparable = snapshot
        comparable.updatedAt = lastWritten?.updatedAt ?? snapshot.updatedAt
        guard comparable != lastWritten else { return }
        lastWritten = snapshot
        SnapshotStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Lets the widget write as this person (shared Keychain group).
    static func saveCredentials() {
        guard let user = Auth.auth().currentUser, let refreshToken = user.refreshToken,
              let options = FirebaseApp.app()?.options, let projectId = options.projectID,
              let apiKey = options.apiKey else { return }
        SharedCredentials(uid: user.uid, refreshToken: refreshToken, apiKey: apiKey, projectId: projectId,
                          emulatorHost: FirebaseBootstrap.usesEmulator ? "127.0.0.1" : nil).save()
    }

    static func signedOut() {
        SharedCredentials.clear()
        SnapshotStore.clear()
        lastWritten = nil
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Widget taps made while offline.
    static func flushPendingWrites() {
        let pending = PendingWrites.take()
        guard !pending.isEmpty else { return }
        Task {
            for write in pending {
                try? await ItemActions.markBought(householdId: write.householdId, listId: write.listId,
                                                  itemId: write.itemId)
            }
        }
    }
}
