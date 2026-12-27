import AuthenticationServices
import OSLog
import SwiftUI

/// Settings (US-9): household, notification toggles, test notification, sign out, version.
struct SettingsView: View {
    @Environment(AppSession.self) private var session
    @Environment(NotificationManager.self) private var notifications
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.authorizationController) private var authorizationController
    @State private var confirmSignOut = false
    @State private var confirmDelete = false
    @State private var confirmDeleteWithoutApple = false
    @State private var deleting = false
    @State private var deleteError: String?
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
                    NavigationLink("Privacy") { InfoPage.privacy }
                    NavigationLink("Help") { InfoPage.help }
                }

                Section {
                    Button("Sign out", role: .destructive) { confirmSignOut = true }
                }

                Section {
                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        HStack {
                            Text("Delete account")
                            if deleting { Spacer(); ProgressView() }
                        }
                    }
                    .disabled(deleting)
                } footer: {
                    if let deleteError {
                        Text(deleteError).foregroundStyle(.red)
                    }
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
            .alert("Delete your account?", isPresented: $confirmDelete) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) { deleteAccount(disconnectApple: AppleSignIn.isAppleUser) }
            } message: {
                Text(deleteMessage)
            }
            .alert("Couldn’t disconnect from Apple", isPresented: $confirmDeleteWithoutApple) {
                Button("Cancel", role: .cancel) {}
                Button("Delete anyway", role: .destructive) { deleteAccount(disconnectApple: false) }
            } message: {
                Text("You can still delete your account. Afterwards, remove \(AppConfig.displayName) yourself in iPhone Settings → your name → Sign in with Apple.")
            }
            .task { await notifications.refreshStatus() }
        }
    }

    private var deleteMessage: String {
        if let household = session.household, household.memberIds.count > 1 {
            return String(localized: "Your name and sign-in are removed. Your partner keeps the household and all lists. This can’t be undone.")
        }
        return String(localized: "Your name, sign-in, household and all lists are deleted. This can’t be undone.")
    }

    /// Apple first, while still signed in; then the server deletes the data. Cancelling Apple's sheet
    /// deletes nothing. If Apple fails for another reason, the person can still choose to delete.
    private func deleteAccount(disconnectApple: Bool) {
        deleting = true
        deleteError = nil
        Task {
            defer { deleting = false }
            if disconnectApple {
                do {
                    try await AppleSignIn.disconnect(using: authorizationController)
                } catch let error as ASAuthorizationError where error.code == .canceled {
                    return
                } catch {
                    Logger(subsystem: AppIdentity.bundleID, category: "account")
                        .error("Apple disconnect failed: \(String(describing: error), privacy: .public)")
                    confirmDeleteWithoutApple = true
                    return
                }
            }
            do {
                try await session.deleteAccount()
                dismiss()
            } catch {
                deleteError = FriendlyError.message(error)
            }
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
