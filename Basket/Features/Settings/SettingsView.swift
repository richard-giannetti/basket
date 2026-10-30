import SwiftUI

/// Minimal settings for Phase 1: name, partner, sign out, version. More arrives in Phases 3–4.
struct SettingsView: View {
    @Environment(AppSession.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var confirmSignOut = false

    var body: some View {
        NavigationStack {
            Form {
                if let uid = session.uid, let household = session.household {
                    Section("Household") {
                        LabeledContent("You", value: household.name(of: uid) ?? "")
                        LabeledContent("Partner", value: household.partnerId(of: uid)
                            .flatMap(household.name(of:)) ?? String(localized: "Not joined yet"))
                    }
                    if !household.isFull {
                        Section {
                            InviteCard()
                                .listRowInsets(EdgeInsets())
                                .listRowBackground(Color.clear)
                        }
                    }
                }
                Section {
                    Button("Sign out", role: .destructive) { confirmSignOut = true }
                }
                Section {
                    LabeledContent("Version", value: "\(AppConfig.version) (\(AppConfig.build))")
                    #if DEBUG
                    if FirebaseBootstrap.usesEmulator {
                        LabeledContent("Server", value: "Local test server")
                    }
                    #endif
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .confirmationDialog("Sign out of \(AppConfig.displayName)?", isPresented: $confirmSignOut,
                                titleVisibility: .visible) {
                Button("Sign out", role: .destructive) {
                    session.signOut()
                    dismiss()
                }
            }
        }
    }
}
