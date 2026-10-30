import Foundation

/// Client-side mirror of functions/src/inviteCode.ts, used to check a typed code before sending.
enum InviteCode {
    static let alphabet = Set("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    static let length = 6

    /// Uppercases and strips spaces/dashes; nil when it can't be a valid code.
    static func normalize(_ raw: String) -> String? {
        let code = raw.uppercased().filter { $0 != " " && $0 != "-" }
        guard code.count == length, code.allSatisfy(alphabet.contains) else { return nil }
        return code
    }

    /// "ABC234" → "ABC 234" for easier reading aloud.
    static func display(_ code: String) -> String {
        guard code.count == length else { return code }
        return "\(code.prefix(3)) \(code.suffix(3))"
    }
}

struct Invite: Decodable, Equatable, Sendable {
    let code: String
    let expiresAt: String
}
