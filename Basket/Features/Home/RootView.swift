import SwiftUI

/// Phase 0 placeholder: a calm, empty home screen.
struct RootView: View {
    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: Theme.Spacing.m) {
                Image(systemName: "basket")
                    .font(.system(size: 56, weight: .light))
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text(AppConfig.displayName)
                    .font(Theme.titleFont())
                    .foregroundStyle(Theme.textPrimary)
                Text("Shared shopping lists for the two of you.")
                    .font(.body)
                    .foregroundStyle(Theme.textPrimary.opacity(0.6))
                    .multilineTextAlignment(.center)
            }
            .padding(Theme.Spacing.xl)
        }
    }
}

#Preview {
    RootView()
}
