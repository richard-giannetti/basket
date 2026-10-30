import SwiftUI

/// Picks the screen for where the user is: sign in → name → household → home.
struct RootView: View {
    @Environment(AppSession.self) private var session

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            switch session.stage {
            case .notConfigured:
                NotConfiguredView()
            case .loading:
                ProgressView().accessibilityLabel("Loading")
            case .signedOut:
                SignInView()
            case .needsName:
                DisplayNameView()
            case .needsHousehold:
                HouseholdSetupView()
            case .ready:
                if let uid = session.uid, let householdId = session.household?.id {
                    ListsView(householdId: householdId, uid: uid).id(householdId)
                }
            }
        }
        .animation(.spring(duration: 0.35, bounce: 0.2), value: session.stage)
        .task { session.start() }
    }
}

private struct NotConfiguredView: View {
    var body: some View {
        ContentUnavailableView("Not connected yet",
                               systemImage: "icloud.slash",
                               description: Text("This build has no backend settings."))
    }
}

#Preview {
    RootView().environment(AppSession())
}
