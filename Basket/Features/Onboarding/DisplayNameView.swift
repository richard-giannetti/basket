import SwiftUI

/// Asks for a display name on first launch (Apple's "Hide my email" means we never rely on email).
struct DisplayNameView: View {
    @Environment(AppSession.self) private var session
    @State private var name = ""
    @State private var errorMessage: String?
    @State private var busy = false
    @FocusState private var focused: Bool

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            Text("What should we call you?")
                .font(Theme.titleFont(.title))
                .foregroundStyle(Theme.textPrimary)
            Text("Your partner sees this name, like “Sam bought Milk”.")
                .font(.body)
                .foregroundStyle(Theme.textPrimary.opacity(0.6))

            TextField("Your first name", text: $name)
                .textContentType(.givenName)
                .submitLabel(.continue)
                .focused($focused)
                .onSubmit(save)
                .padding(Theme.Spacing.l)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.row).fill(Theme.card))

            Button("Continue", action: save)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(trimmed.isEmpty || busy)

            ErrorText(message: errorMessage)
            Spacer()
        }
        .padding(Theme.Spacing.xl)
        .onAppear {
            if name.isEmpty, let suggested = session.suggestedName { name = suggested }
            focused = true
        }
    }

    private func save() {
        guard !trimmed.isEmpty, !busy else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                try await session.saveDisplayName(trimmed)
            } catch {
                errorMessage = String(localized: "Couldn't save your name. Please try again.")
            }
        }
    }
}
