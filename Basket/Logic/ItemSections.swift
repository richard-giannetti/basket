import Foundation

/// Splits a list's items into the sections shown on screen (pure, unit-tested).
struct ItemSections: Equatable {
    struct Group: Identifiable, Equatable {
        let id: String
        let category: Category?
        let items: [Item]
    }

    /// To buy, grouped by category in shop order, newest first inside each group.
    var toBuy: [Group] = []
    /// Bought with a restock date: comes back by itself. Earliest first.
    var comingBack: [Item] = []
    /// Bought, no restock. Most recent first.
    var bought: [Item] = []

    var toBuyCount: Int { toBuy.reduce(0) { $0 + $1.items.count } }

    static func build(items: [Item], categories: [Category]) -> ItemSections {
        let byId = Dictionary(categories.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var sections = ItemSections()

        let unbought = items.filter { !$0.isBought }
        let grouped = Dictionary(grouping: unbought) { item -> String in
            guard let id = item.categoryId, byId[id] != nil else { return Category.otherId }
            return id
        }
        sections.toBuy = grouped
            .map { id, items in Group(id: id, category: byId[id], items: items.sorted(by: newestFirst)) }
            .sorted { ($0.category?.sortIndex ?? .max, $0.id) < ($1.category?.sortIndex ?? .max, $1.id) }

        sections.comingBack = items.filter(\.isComingBack)
            .sorted { ($0.restockAt ?? .distantFuture) < ($1.restockAt ?? .distantFuture) }
        sections.bought = items.filter { $0.isBought && $0.restockAt == nil }
            .sorted { ($0.boughtAt ?? .distantFuture) > ($1.boughtAt ?? .distantFuture) }
        return sections
    }

    /// Items not yet confirmed by the server have no addedAt and count as newest.
    private static func newestFirst(_ a: Item, _ b: Item) -> Bool {
        (a.addedAt ?? .distantFuture, a.id) > (b.addedAt ?? .distantFuture, b.id)
    }
}

enum ItemRules {
    static func normalizedName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// Same rule as `slug` in functions/src/catalogSeed.ts: "Jamón serrano" → "jamon-serrano".
    static func slug(_ name: String) -> String {
        name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .lowercased()
            .components(separatedBy: CharacterSet.lowercaseLetters.union(.decimalDigits).inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
    }

    /// US-5: same name (case-insensitive) already waiting to be bought.
    static func isDuplicate(_ name: String, in items: [Item]) -> Bool {
        let key = normalizedName(name)
        return items.contains { !$0.isBought && $0.nameLower == key }
    }

    /// Tap a tile again = quantity +1. "" → "2", "2" → "3", "2 kg" → "3 kg".
    static func incrementQuantity(_ quantity: String?) -> String {
        let text = quantity?.trimmingCharacters(in: .whitespaces) ?? ""
        let digits = text.prefix { $0.isNumber }
        guard let number = Int(digits) else { return "2" }
        return "\(number + 1)" + text.dropFirst(digits.count)
    }
}
