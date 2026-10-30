import SwiftUI

/// One-line explanation before iOS asks for notification permission (App Store checklist).
struct NotificationPrimerSheet: View {
    let partnerName: String?
    @Environment(NotificationManager.self) private var notifications
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            content
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Theme.background.ignoresSafeArea())
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .interactiveDismissDisabled()
    }

    private var content: some View {
        VStack(spacing: Theme.Spacing.l) {
            Image(systemName: "bell.badge")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(.tint)
                .padding(.top, Theme.Spacing.xl)
                .accessibilityHidden(true)
            Text("Know the moment it’s bought")
                .font(Theme.titleFont(.title2))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
            Text("We’ll let you know when \(partnerName ?? String(localized: "your partner")) adds or buys something. Never about your own taps.")
                .font(.body)
                .foregroundStyle(Theme.textPrimary.opacity(0.6))
                .multilineTextAlignment(.center)
            Button("Turn on notifications") {
                Task {
                    await notifications.requestPermission()
                    dismiss()
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            Button("Not now") {
                notifications.dismissExplanation()
                dismiss()
            }
            .frame(minHeight: 44)
        }
        .padding(Theme.Spacing.xl)
    }
}
