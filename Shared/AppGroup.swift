import Foundation

/// Shared container used by the app, the widget and the notification service extension.
enum AppGroup {
    static let id = "group.com.richardgiannetti.basket"

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
    }

    static var defaults: UserDefaults? { UserDefaults(suiteName: id) }
}
