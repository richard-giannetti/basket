import Foundation

/// Small copy of the household's lists that widgets read (docs/04 "Rules that keep widgets
/// fresh"). Written by the app on every change and by the notification extension on each push.
struct WidgetSnapshot: Codable, Equatable, Sendable {
    struct Item: Codable, Equatable, Identifiable, Sendable {
        var id: String
        var name: String
        var emoji: String
        var detail: String?
    }

    struct List: Codable, Equatable, Identifiable, Sendable {
        var id: String
        var name: String
        var colorHex: String
        var iconSymbol: String
        var unboughtCount: Int
        /// Newest first, at most 8.
        var items: [Item]
    }

    var householdId: String
    var lists: [List]
    var updatedAt: Date

    static let maxItems = 8

    func list(_ id: String?) -> List? {
        guard let id else { return lists.first }
        return lists.first { $0.id == id } ?? lists.first
    }

    mutating func removeItem(_ itemId: String, from listId: String) {
        guard let i = lists.firstIndex(where: { $0.id == listId }) else { return }
        let before = lists[i].items.count
        lists[i].items.removeAll { $0.id == itemId }
        if lists[i].items.count < before || before == 0 {
            lists[i].unboughtCount = max(0, lists[i].unboughtCount - 1)
        }
        updatedAt = .now
    }

    mutating func addItem(_ item: Item, to listId: String) {
        guard let i = lists.firstIndex(where: { $0.id == listId }),
              !lists[i].items.contains(where: { $0.id == item.id }) else { return }
        lists[i].items.insert(item, at: 0)
        lists[i].items = Array(lists[i].items.prefix(Self.maxItems))
        lists[i].unboughtCount += 1
        updatedAt = .now
    }
}

/// Reads and writes the snapshot file in the App Group container.
enum SnapshotStore {
    private static var url: URL? { AppGroup.containerURL?.appendingPathComponent("widget-snapshot.json") }

    static func load() -> WidgetSnapshot? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    static func save(_ snapshot: WidgetSnapshot) {
        guard let url, let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: url, options: .atomic)
    }

    static func update(_ change: (inout WidgetSnapshot) -> Void) {
        guard var snapshot = load() else { return }
        change(&snapshot)
        save(snapshot)
    }

    static func clear() {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
    }
}
