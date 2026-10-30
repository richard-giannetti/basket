import AppIntents
import SwiftUI
import WidgetKit

@main
struct BasketWidgetBundle: WidgetBundle {
    var body: some Widget {
        ListWidget()
    }
}

struct ListEntry: TimelineEntry {
    let date: Date
    let householdId: String?
    let list: WidgetSnapshot.List?
}

struct ListProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ListEntry {
        ListEntry(date: .now, householdId: nil, list: .init(
            id: "sample", name: "Groceries", colorHex: "#8DB596", iconSymbol: "cart", unboughtCount: 3,
            items: [.init(id: "1", name: "Milk", emoji: "🥛"), .init(id: "2", name: "Bananas", emoji: "🍌"),
                    .init(id: "3", name: "Nappies", emoji: "🧷", detail: "Size 4")]))
    }

    func snapshot(for configuration: SelectListIntent, in context: Context) async -> ListEntry {
        entry(for: configuration) ?? placeholder(in: context)
    }

    func timeline(for configuration: SelectListIntent, in context: Context) async -> Timeline<ListEntry> {
        let current = entry(for: configuration) ?? ListEntry(date: .now, householdId: nil, list: nil)
        // The app and the notification extension reload widgets on every change; this is a fallback.
        return Timeline(entries: [current], policy: .after(.now.addingTimeInterval(30 * 60)))
    }

    private func entry(for configuration: SelectListIntent) -> ListEntry? {
        guard let snapshot = SnapshotStore.load() else { return nil }
        return ListEntry(date: .now, householdId: snapshot.householdId, list: snapshot.list(configuration.list?.id))
    }
}

struct ListWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ListWidget", intent: SelectListIntent.self, provider: ListProvider()) { entry in
            ListWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetTheme.background }
        }
        .configurationDisplayName("Shopping list")
        .description("See what’s left to buy and tick items off.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular])
    }
}

enum WidgetTheme {
    static let background = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0x1E / 255, green: 0x1A / 255, blue: 0x17 / 255, alpha: 1)
        : UIColor(red: 0xFA / 255, green: 0xEF / 255, blue: 0xE6 / 255, alpha: 1) })
    static let text = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0xF5 / 255, green: 0xED / 255, blue: 0xE6 / 255, alpha: 1)
        : UIColor(red: 0x2B / 255, green: 0x24 / 255, blue: 0x20 / 255, alpha: 1) })
    static let accent = Color(hex: "#C8664E")
}

struct ListWidgetView: View {
    let entry: ListEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let list = entry.list {
            content(list)
                .widgetURL(URL(string: "basket://list/\(list.id)"))
        } else {
            VStack(spacing: 4) {
                Image(systemName: "basket").font(.title2).foregroundStyle(WidgetTheme.accent)
                Text("Open Basket to set up").font(.caption).foregroundStyle(WidgetTheme.text)
                    .multilineTextAlignment(.center)
            }
        }
    }

    @ViewBuilder
    private func content(_ list: WidgetSnapshot.List) -> some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: list.iconSymbol).font(.caption2)
                    Text("\(list.unboughtCount)").font(.title3.bold())
                }
            }
        case .accessoryRectangular:
            // Counts only on the lock screen (privacy).
            VStack(alignment: .leading) {
                Label(list.name, systemImage: list.iconSymbol).font(.headline)
                Text(list.unboughtCount == 0 ? String(localized: "All done") : String(localized: "\(list.unboughtCount) to buy"))
            }
        case .systemSmall:
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: list.iconSymbol)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(Color(hex: list.colorHex)))
                Spacer()
                Text("\(list.unboughtCount)")
                    .font(.system(size: 40, weight: .semibold, design: .serif))
                    .foregroundStyle(WidgetTheme.text)
                Text(list.unboughtCount == 0 ? String(localized: "All done") : String(localized: "to buy · \(list.name)"))
                    .font(.caption)
                    .foregroundStyle(WidgetTheme.text.opacity(0.6))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            itemsView(list, limit: family == .systemLarge ? 8 : 4)
        }
    }

    private func itemsView(_ list: WidgetSnapshot.List, limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(list.name)
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(WidgetTheme.text)
                Text("\(list.unboughtCount)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(WidgetTheme.text.opacity(0.6))
                Spacer()
                Link(destination: URL(string: "basket://list/\(list.id)")!) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color(hex: list.colorHex))
                }
                .accessibilityLabel("Add item")
            }
            if list.items.isEmpty {
                Spacer()
                Text("All done — nice.")
                    .font(.system(.subheadline, design: .serif))
                    .foregroundStyle(WidgetTheme.text.opacity(0.7))
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                ForEach(list.items.prefix(limit)) { item in
                    HStack(spacing: 8) {
                        if let householdId = entry.householdId {
                            Button(intent: MarkBoughtIntent(householdId: householdId, listId: list.id, itemId: item.id)) {
                                Image(systemName: "circle")
                                    .font(.title3)
                                    .foregroundStyle(WidgetTheme.text.opacity(0.4))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Mark \(item.name) as bought")
                        }
                        Text(item.emoji)
                        Text(item.name)
                            .font(.subheadline)
                            .foregroundStyle(WidgetTheme.text)
                            .lineLimit(1)
                        if let detail = item.detail {
                            Text(detail).font(.caption).foregroundStyle(WidgetTheme.text.opacity(0.5)).lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }
}
