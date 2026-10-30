import Foundation

/// `households/{householdId}` (docs/05-architecture.md).
struct Household: Codable, Equatable, Sendable, Identifiable {
    var id: String = ""
    var name: String
    var ownerId: String
    var memberIds: [String]
    var memberNames: [String: String]?

    static let maxMembers = 2

    var isFull: Bool { memberIds.count >= Self.maxMembers }

    func partnerId(of uid: String) -> String? {
        memberIds.first { $0 != uid }
    }

    func name(of uid: String) -> String? {
        guard let name = memberNames?[uid], !name.isEmpty else { return nil }
        return name
    }

    enum CodingKeys: String, CodingKey {
        case name, ownerId, memberIds, memberNames
    }
}
