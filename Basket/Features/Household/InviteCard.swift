import SwiftUI

/// US-2: shows a fresh 6-character invite code with a Share button.
struct InviteCard: View {
    @State private var invite: Invite?
    @State private var busy = false
    @State private var errorMessage: String?

    var body: some View {
        Card {
            Text("Invite your partner")
                .font(Theme.titleFont(.title3))
                .foregroundStyle(Theme.textPrimary)

            if let invite {
                Text(InviteCode.display(invite.code))
                    .font(.system(.largeTitle, design: .monospaced, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .frame(maxWidth: .infinity)
                    .textSelection(.enabled)
                    .accessibilityLabel("Invite code \(invite.code.map(String.init).joined(separator: " "))")
                Text("Works once, for 24 hours.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary.opacity(0.6))
                    .frame(maxWidth: .infinity)

                ShareLink(item: shareText(invite.code)) {
                    Label("Share code", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(PrimaryButtonStyle())

                Button("Make a new code") { Task { await load() } }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .disabled(busy)
            } else if busy {
                ProgressView().frame(maxWidth: .infinity, minHeight: 80)
            } else {
                ErrorText(message: errorMessage)
                Button("Try again") { Task { await load() } }
                    .buttonStyle(PrimaryButtonStyle(prominent: false))
            }
        }
        .task { if invite == nil { await load() } }
    }

    private func shareText(_ code: String) -> String {
        String(localized: "Join me on \(AppConfig.displayName) so we share one shopping list. Open the app, tap “Join with a code” and type \(code).")
    }

    private func load() async {
        busy = true
        defer { busy = false }
        do {
            invite = try await HouseholdService.createInvite()
            errorMessage = nil
        } catch {
            errorMessage = FriendlyError.message(error)
        }
    }
}
