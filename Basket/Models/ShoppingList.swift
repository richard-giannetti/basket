import Foundation

/// `households/{id}/lists/{listId}`.
struct ShoppingList: Codable, Identifiable, Equatable, Hashable, Sendable {
    var id: String = ""
    var name: String
    var iconSymbol: String
    var colorHex: String
    var sortIndex: Double
    var createdBy: String?

    enum CodingKeys: String, CodingKey {
        case name, iconSymbol, colorHex, sortIndex, createdBy
    }
}
