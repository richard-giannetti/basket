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
}
