import Foundation
import Security

/// What the widget needs to write to Firestore as the signed-in person, stored in a Keychain
/// access group shared by the app and its extensions (never in plain files).
struct SharedCredentials: Codable, Sendable {
    var uid: String
    var refreshToken: String
    var apiKey: String
    var projectId: String
    /// "127.0.0.1" when the simulator app talks to the local emulators; nil for the real project.
    var emulatorHost: String?

    private static let service = "com.richardgiannetti.basket.shared"
    private static let account = "firebase-user"

    /// "<TeamID>.com.richardgiannetti.basket.shared", discovered from the Keychain's default group.
    private static var accessGroup: String? {
        let probe: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.richardgiannetti.basket.probe",
            kSecAttrAccount as String: "probe",
            kSecReturnAttributes as String: true,
        ]
        var result: CFTypeRef?
        var status = SecItemCopyMatching(probe as CFDictionary, &result)
        if status == errSecItemNotFound {
            var add = probe
            add[kSecValueData as String] = Data()
            status = SecItemAdd(add as CFDictionary, &result)
        }
        guard status == errSecSuccess,
              let attributes = result as? [String: Any],
              let group = attributes[kSecAttrAccessGroup as String] as? String,
              let prefix = group.split(separator: ".").first else { return nil }
        return "\(prefix).\(service)"
    }

    private static func query() -> [String: Any] {
        var q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        if let accessGroup { q[kSecAttrAccessGroup as String] = accessGroup }
        return q
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        SecItemDelete(Self.query() as CFDictionary)
        var add = Self.query()
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }

    static func load() -> SharedCredentials? {
        var q = query()
        q[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(SharedCredentials.self, from: data)
    }

    static func clear() {
        SecItemDelete(query() as CFDictionary)
    }
}
