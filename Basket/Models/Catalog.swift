import Foundation

/// `households/{id}/categories/{categoryId}` — family-friendly shop sections.
struct Category: Codable, Identifiable, Equatable, Sendable {
    var id: String = ""
    var name: String
    var emoji: String
    var sortIndex: Int
    var hidden: Bool?

    static let otherId = "other"

    enum CodingKeys: String, CodingKey { case name, emoji, sortIndex, hidden }
}

/// `households/{id}/catalog/{itemId}` — an emoji tile on the add screen.
struct CatalogItem: Codable, Identifiable, Equatable, Sendable {
    var id: String = ""
    var name: String
    var emoji: String
    var categoryId: String
    var variant: String?
    var defaultRestockDays: Int?
    var purchaseCount: Int?
    var lastPurchasedAt: Date?
    var hidden: Bool?
    var custom: Bool?

    enum CodingKeys: String, CodingKey {
        case name, emoji, categoryId, variant, defaultRestockDays, purchaseCount, lastPurchasedAt, hidden, custom
    }
}
