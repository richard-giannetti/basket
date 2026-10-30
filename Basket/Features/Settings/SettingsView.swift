import SwiftUI

/// Settings (US-9): household, notification toggles, test notification, sign out, version.
struct SettingsView: View {
    @Environment(AppSession.self) private var session
    @Environment(NotificationManager.self) private var notifications
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var confirmSignOut = false
    @State private var testMessage: String?
    @State private var sendingTest = false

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
                    switch notifications.status {
                    case .denied:
                        Button("Turn on in iOS Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                    case .notDetermined:
                        Button("Turn on notifications") { Task { await notifications.requestPermission() } }
                    default:
                        EmptyView()
                    }
                    Toggle("When something is added", isOn: preference("notifyOnAdd", \.notifyOnAdd))
                    Toggle("When something is bought", isOn: preference("notifyOnBuy", \.notifyOnBuy))
                    Toggle("When items come back", isOn: preference("notifyOnRestock", \.notifyOnRestock))
                    Button {
                        sendTest()
                    } label: {
                        HStack {
                            Text("Send test notification")
                            if sendingTest { Spacer(); ProgressView() }
                        }
                    }
                    .disabled(sendingTest)
                } header: {
                    Text("Notifications")
                } footer: {
                    Text(testMessage ?? String(localized: "You’re never notified about your own changes. Mute a single list from its ··· menu."))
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
            .task { await notifications.refreshStatus() }
        }
    }

    /// On by default (PRD decision 30 Oct 2026).
    private func preference(_ key: String, _ path: KeyPath<AppUser, Bool?>) -> Binding<Bool> {
        Binding(get: { session.user?[keyPath: path] ?? true },
                set: { session.setPreference(key, $0) })
    }

    private func sendTest() {
        sendingTest = true
        Task {
            defer { sendingTest = false }
            do {
                try await HouseholdService.sendTestNotification()
                testMessage = String(localized: "Sent. It should arrive within a few seconds.")
            } catch {
                testMessage = FriendlyError.message(error)
            }
        }
    }
}
