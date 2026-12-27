import Foundation

/// This copy's bundle ID (`BASKET_BUNDLE_ID` in Config/). The app and both extensions carry it in
/// their Info.plist, because `Bundle.main` in an extension has the extension's own ID.
enum AppIdentity {
    static let bundleID: String =
        Bundle.main.object(forInfoDictionaryKey: "BasketBundleID") as? String ?? "com.example.basket"
}

/// Shared container used by the app, the widget and the notification service extension.
enum AppGroup {
    static let id = "group.\(AppIdentity.bundleID)"

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
    }

    static var defaults: UserDefaults? { UserDefaults(suiteName: id) }
}
