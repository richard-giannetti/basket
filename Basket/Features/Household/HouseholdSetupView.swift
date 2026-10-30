import SwiftUI

/// US-2 / US-3: create a household or join one with a code.
struct HouseholdSetupView: View {
    @State private var showJoin = false
    @State private var busy = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                Text("Set up your household")
                    .font(Theme.titleFont(.title))
                    .foregroundStyle(Theme.textPrimary)
                Text("One of you creates it, the other joins with a code.")
                    .font(.body)
                    .foregroundStyle(Theme.textPrimary.opacity(0.6))

                Spacer()

                Button {
                    create()
                } label: {
                    if busy { ProgressView().tint(.white) } else { Text("Create household") }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(busy)

                Button("Join with a code") { showJoin = true }
                    .buttonStyle(PrimaryButtonStyle(prominent: false))
                    .disabled(busy)

                ErrorText(message: errorMessage)
                    .frame(maxWidth: .infinity)
            }
            .padding(Theme.Spacing.xl)
            .background(Theme.background.ignoresSafeArea())
            .navigationDestination(isPresented: $showJoin) { JoinHouseholdView() }
        }
    }

    private func create() {
        busy = true
        errorMessage = nil
        Task {
            defer { busy = false }
            do {
                try await HouseholdService.createHousehold()
            } catch {
                errorMessage = FriendlyError.message(error)
            }
        }
    }
}
