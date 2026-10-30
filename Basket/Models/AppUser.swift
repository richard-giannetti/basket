import FirebaseFirestore
import Foundation

/// `users/{uid}` (docs/05-architecture.md).
struct AppUser: Codable, Equatable, Sendable {
    var displayName: String
    var householdId: String?
    var fcmTokens: [String]?
    var notifyOnAdd: Bool?
    var notifyOnBuy: Bool?
    var notifyOnRestock: Bool?
    var mutedListIds: [String]?
}
