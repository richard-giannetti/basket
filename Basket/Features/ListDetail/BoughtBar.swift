import SwiftUI

/// Shown for 5 s after ticking: Undo, and "Bring back in 3 · 7 · 10 · 14 days · Custom · No" (US-6, US-25).
struct BoughtBar: View {
    /// 5 s per the PRD. Tests can stretch it with the launch argument `-boughtBarSeconds 30`.
    static var displaySeconds: Double {
        let override = UserDefaults.standard.double(forKey: "boughtBarSeconds")
        return override > 0 ? override : 5
    }

    let item: Item
    /// The interval chosen last time for this item.
    let preselected: Int?
    let onUndo: () -> Void
    let onRestock: (Int?) -> Void
    @State private var showCustom = false
    @State private var customDays = 21

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack {
                Text("Bought \(item.name)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Spacer()
                Button("Undo", action: onUndo)
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
            Text("Bring back in")
                .font(.caption)
                .foregroundStyle(Theme.textPrimary.opacity(0.6))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.s) {
                    ForEach(RestockSchedule.quickChoices, id: \.self) { days in
                        chip(String(localized: "\(days) days"), selected: preselected == days) { onRestock(days) }
                    }
                    chip(String(localized: "Custom"),
                         selected: preselected.map { !RestockSchedule.quickChoices.contains($0) } ?? false) {
                        customDays = preselected ?? 21
                        showCustom = true
                    }
                    chip(String(localized: "No"), selected: false) { onRestock(nil) }
                }
            }
        }
        .padding(Theme.Spacing.m)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
            .fill(Theme.card)
            .shadow(color: .black.opacity(0.12), radius: 10, y: 2))
        .padding(.horizontal, Theme.Spacing.m)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .alert("Bring back in how many days?", isPresented: $showCustom) {
            TextField("Days", value: $customDays, format: .number)
                .keyboardType(.numberPad)
            Button("Cancel", role: .cancel) {}
            Button("Set") { onRestock(min(max(customDays, 1), 365)) }
        }
    }

    private func chip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, Theme.Spacing.m)
                .frame(minHeight: 36)
                .foregroundStyle(selected ? Color.white : Theme.textPrimary)
                .background(Capsule().fill(selected ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.background)))
        }
        .buttonStyle(.plain)
        .frame(minHeight: 44)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
