import Foundation

/// `households/{id}/lists/{listId}/items/{itemId}`. IDs are made on the phone so offline
/// retries never create duplicates.
struct Item: Codable, Identifiable, Equatable, Sendable {
    var id: String = ""
    var name: String
    var nameLower: String
    var quantity: String?
    var note: String?
    var isBought: Bool
    var emoji: String?
    var categoryId: String?
    var catalogItemId: String?
    var restockDays: Int?
    var restockAt: Date?
    /// Came back by itself from "Coming back" (shows 🔁).
    var restocked: Bool?
    var addedBy: String
    var addedAt: Date?
    var boughtBy: String?
    var boughtAt: Date?

    var isComingBack: Bool { isBought && restockAt != nil }

    /// "2 · size 5" — quantity and note as quiet secondary text.
    var detail: String? {
        let parts = [quantity, note].compactMap { $0?.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    enum CodingKeys: String, CodingKey {
        case name, nameLower, quantity, note, isBought, emoji, categoryId, catalogItemId,
             restockDays, restockAt, restocked, addedBy, addedAt, boughtBy, boughtAt
    }
}
