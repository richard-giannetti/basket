import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import FirebaseFunctions
import Foundation

/// Starts Firebase.
/// - With `GoogleService-Info.plist` in the app (git-ignored): talks to the real project.
/// - Debug builds without it (or with `-useEmulator` launch argument): talks to the local
///   Firebase emulators on this Mac, using the fake `demo-basket` project.
enum FirebaseBootstrap {
    enum Backend { case none, live, emulator }

    @MainActor private(set) static var backend: Backend = .none
    @MainActor static var isConfigured: Bool { backend != .none }
    @MainActor static var usesEmulator: Bool { backend == .emulator }

    @MainActor static func configure() {
        guard backend == .none else { return }
        let hasPlist = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil
        let forceEmulator = ProcessInfo.processInfo.arguments.contains("-useEmulator")

        if hasPlist && !forceEmulator {
            FirebaseApp.configure()
            enableOfflineCache(host: nil)
            backend = .live
            return
        }
        #if DEBUG
        configureEmulator()
        #endif
    }

    #if DEBUG
    @MainActor private static func configureEmulator() {
        // Placeholder values in the right format; the emulators don't check them.
        let options = FirebaseOptions(googleAppID: "1:123456789000:ios:0000000000000000",
                                      gcmSenderID: "123456789000")
        options.projectID = "demo-basket"
        options.apiKey = "AIzaSyDEMO_emulator_only_not_a_real_key"
        options.bundleID = Bundle.main.bundleIdentifier ?? "com.richardgiannetti.basket"
        FirebaseApp.configure(options: options)

        let host = "127.0.0.1"
        Auth.auth().useEmulator(withHost: host, port: 9099)
        enableOfflineCache(host: "\(host):8080")
        Functions.functions(region: AppConfig.firebaseRegion).useEmulator(withHost: host, port: 5001)
        backend = .emulator
    }
    #endif

    /// Offline persistence so edits made with no signal sync later (US-10).
    @MainActor private static func enableOfflineCache(host: String?) {
        let settings = Firestore.firestore().settings
        if let host {
            settings.host = host
            settings.isSSLEnabled = false
        }
        settings.cacheSettings = PersistentCacheSettings()
        Firestore.firestore().settings = settings
    }
}
