import SwiftUI

@main
struct BasketApp: App {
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
                .tint(Theme.accent)
        }
    }
}
