import Foundation
import Testing
@testable import Basket

struct ItemLogicTests {
    private let categories = [
        Category(id: "fruitveg", name: "Fruit & veg", emoji: "🥦", sortIndex: 0),
        Category(id: "dairy", name: "Dairy & eggs", emoji: "🧀", sortIndex: 3),
        Category(id: "other", name: "Other", emoji: "🛒", sortIndex: 13),
    ]

    private func item(_ name: String, category: String? = nil, bought: Bool = false,
                      added: TimeInterval? = 0, boughtAt: TimeInterval? = nil, restockAt: TimeInterval? = nil) -> Item {
        Item(id: name, name: name, nameLower: name.lowercased(), isBought: bought, categoryId: category,
             restockAt: restockAt.map { Date(timeIntervalSince1970: $0) }, addedBy: "u1",
             addedAt: added.map { Date(timeIntervalSince1970: $0) },
             boughtAt: boughtAt.map { Date(timeIntervalSince1970: $0) })
    }

    @Test func groupsToBuyByCategoryInShopOrder() {
        let s = ItemSections.build(items: [
            item("Milk", category: "dairy"), item("Bananas", category: "fruitveg"), item("Mystery", category: "nope"),
        ], categories: categories)
        #expect(s.toBuy.map(\.id) == ["fruitveg", "dairy", "other"])
        #expect(s.toBuyCount == 3)
    }

    @Test func newestFirstInsideAGroupAndPendingCountsAsNewest() {
        let s = ItemSections.build(items: [
            item("Old", category: "dairy", added: 1), item("New", category: "dairy", added: 5),
            item("Pending", category: "dairy", added: nil),
        ], categories: categories)
        #expect(s.toBuy.first?.items.map(\.name) == ["Pending", "New", "Old"])
    }

    @Test func splitsBoughtAndComingBack() {
        let s = ItemSections.build(items: [
            item("A", bought: true, boughtAt: 1), item("B", bought: true, boughtAt: 9),
            item("Nappies", bought: true, boughtAt: 2, restockAt: 50), item("Formula", bought: true, boughtAt: 3, restockAt: 20),
        ], categories: categories)
        #expect(s.bought.map(\.name) == ["B", "A"])
        #expect(s.comingBack.map(\.name) == ["Formula", "Nappies"])
        #expect(s.toBuy.isEmpty)
    }

    @Test func duplicateIgnoresCaseSpacesAndBoughtItems() {
        let items = [item("Milk"), item("Eggs", bought: true)]
        #expect(ItemRules.isDuplicate("  milk ", in: items))
        #expect(!ItemRules.isDuplicate("eggs", in: items))
    }

    @Test func incrementsQuantity() {
        #expect(ItemRules.incrementQuantity(nil) == "2")
        #expect(ItemRules.incrementQuantity("2") == "3")
        #expect(ItemRules.incrementQuantity("2 kg") == "3 kg")
        #expect(ItemRules.incrementQuantity("a few") == "2")
    }

    @Test func restockReturnsAtEightInTheMorning() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))
        let from = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 3, hour: 19)))
        let back = RestockSchedule.date(days: 7, from: from, calendar: calendar)
        let parts = calendar.dateComponents([.day, .hour, .minute], from: back)
        #expect(parts.day == 10 && parts.hour == 8 && parts.minute == 0)
    }

    @Test func findsDueItems() {
        let now = Date(timeIntervalSince1970: 100)
        let items = [item("Due", bought: true, restockAt: 50), item("Later", bought: true, restockAt: 500), item("Plain")]
        #expect(RestockSchedule.dueItems(items, now: now).map(\.name) == ["Due"])
    }

    @Test func slugMatchesServerCatalogIds() {
        #expect(ItemRules.slug("Jamón serrano") == "jamon-serrano")
        #expect(ItemRules.slug("olive oil") == "olive-oil")
        #expect(ItemRules.slug("Kids' yogurts") == "kids-yogurts")
        #expect(ItemRules.slug("Washing-up liquid") == "washing-up-liquid")
    }

    @Test func suggestsEmoji() {
        #expect(EmojiSuggester.suggest(for: "Goat cheese") == "🧀")
        #expect(EmojiSuggester.suggest(for: "Zzz") == "🛒")
    }
}
