import SwiftUI

/// US-3: type the 6-character code your partner shared.
struct JoinHouseholdView: View {
    @State private var code = ""
    @State private var busy = false
    @State private var errorMessage: String?
    @FocusState private var focused: Bool

    private var normalized: String? { InviteCode.normalize(code) }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            Text("Join with a code")
                .font(Theme.titleFont(.title))
                .foregroundStyle(Theme.textPrimary)
            Text("Ask your partner for the 6-character code on their Invite screen.")
                .font(.body)
                .foregroundStyle(Theme.textPrimary.opacity(0.6))

            TextField("ABC 234", text: $code)
                .font(.system(.title, design: .monospaced, weight: .semibold))
                .multilineTextAlignment(.center)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .submitLabel(.join)
                .focused($focused)
                .onSubmit(join)
                .padding(Theme.Spacing.l)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.row).fill(Theme.card))
                .accessibilityLabel("Invite code")
                .onChange(of: code) { errorMessage = nil }

            Button {
                join()
            } label: {
                if busy { ProgressView().tint(.white) } else { Text("Join household") }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(normalized == nil || busy)

            ErrorText(message: errorMessage)
                .frame(maxWidth: .infinity)
            Spacer()
        }
        .padding(Theme.Spacing.xl)
        .background(Theme.background.ignoresSafeArea())
        .onAppear { focused = true }
    }

    private func join() {
        guard let normalized, !busy else { return }
        busy = true
        errorMessage = nil
        Task {
            defer { busy = false }
            do {
                try await HouseholdService.join(code: normalized)
                // AppSession's listener moves us to Home once the household shows up.
            } catch {
                errorMessage = FriendlyError.message(error)
            }
        }
    }
}
