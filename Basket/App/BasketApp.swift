import SwiftUI

@main
struct BasketApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var session: AppSession

    init() {
        FirebaseBootstrap.configure()
        Theme.applyNavigationBarFonts()
        _session = State(initialValue: AppSession())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session)
                .environment(NotificationManager.shared)
                .tint(Theme.accent)
                // basket://list/<listId> opens a list (widgets, Siri, shortcuts).
                .onOpenURL { url in
                    guard url.scheme == "basket", url.host() == "list" else { return }
                    NotificationManager.shared.pendingListId = url.lastPathComponent
                }
        }
    }
}
