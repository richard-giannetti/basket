import SwiftUI

@main
struct BasketApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var session: AppSession
    @Environment(\.scenePhase) private var scenePhase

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
                .onChange(of: scenePhase) {
                    guard scenePhase == .active else { return }
                    WidgetSync.flushPendingWrites()
                    Task { await NotificationManager.shared.refreshStatus() }
                }
                .onOpenURL { url in
                    guard url.scheme == "basket", url.host() == "list" else { return }
                    NotificationManager.shared.pendingListId = url.lastPathComponent
                }
        }
    }
}
