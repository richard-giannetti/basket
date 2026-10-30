import FirebaseCore
import Foundation

/// Starts Firebase when the project's `GoogleService-Info.plist` is present.
/// The plist is git-ignored; without it the app still launches (Phase 0) but has no backend.
enum FirebaseBootstrap {
    @MainActor private(set) static var isConfigured = false

    @MainActor static func configure() {
        guard !isConfigured,
              Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil
        else { return }
        FirebaseApp.configure()
        isConfigured = true
    }
}
