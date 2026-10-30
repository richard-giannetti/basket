import Foundation

/// App-wide constants. The visible name comes from `APP_DISPLAY_NAME` in project.yml,
/// so renaming the app is a one-line change there.
enum AppConfig {
    static let displayName: String =
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Basket"

    static let version: String =
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"

    static let build: String =
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"

    static let firebaseRegion = "europe-west1"

    /// Hosted on Firebase Hosting from site/ (firebase.json).
    static let privacyPolicyURL = URL(string: "https://basket-app-57a1b.web.app/privacy.html")!
    static let supportURL = URL(string: "https://basket-app-57a1b.web.app/support.html")!
}
