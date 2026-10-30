import SwiftUI

/// One item: tick circle, emoji, name, quiet details, who added it.
struct ItemRow: View {
    let item: Item
    /// Partner's initial when they added it; nil for your own items.
    let addedByInitial: String?
    let boughtByName: String?
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Button(action: onToggle) {
                Image(systemName: item.isBought ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(item.isBought ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.textPrimary.opacity(0.35)))
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.isBought ? "Mark \(item.name) as not bought" : "Mark \(item.name) as bought")

            Text(item.emoji ?? "🛒")
                .font(.title3)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Theme.Spacing.xs) {
                    Text(item.name)
                        .font(.body)
                        .foregroundStyle(Theme.textPrimary)
                    if item.restocked == true && !item.isBought {
                        Text("🔁").font(.caption).accessibilityLabel("Came back")
                    }
                }
                if let secondary {
                    Text(secondary)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textPrimary.opacity(0.6))
                }
            }
            Spacer(minLength: 0)
            if let addedByInitial, !item.isBought {
                Text(addedByInitial)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(.tint.opacity(0.7)))
                    .accessibilityLabel("Added by partner")
            }
        }
        .opacity(item.isBought && !item.isComingBack ? 0.55 : 1)
        .accessibilityElement(children: .contain)
    }

    private var secondary: String? {
        if let restockAt = item.restockAt, item.isBought {
            return RestockSchedule.backLabel(restockAt)
        }
        if item.isBought {
            let when = item.boughtAt?.formatted(date: .omitted, time: .shortened)
            return [boughtByName, when].compactMap { $0 }.joined(separator: " · ")
        }
        return item.detail
    }
}
