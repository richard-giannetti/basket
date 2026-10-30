import Foundation

/// Tiny Firestore client for extensions, which are too memory-limited for the full Firebase SDK.
/// Writes go through the same security rules and trigger the same notifications as the app.
enum FirestoreREST {
    enum Failure: Error { case notSignedIn, http(Int) }

    private static func idToken(_ c: SharedCredentials) async throws -> String {
        let base = c.emulatorHost.map { "http://\($0):9099/securetoken.googleapis.com" } ?? "https://securetoken.googleapis.com"
        var request = URLRequest(url: URL(string: "\(base)/v1/token?key=\(c.apiKey)")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let token = c.refreshToken.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? c.refreshToken
        request.httpBody = Data("grant_type=refresh_token&refresh_token=\(token)".utf8)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let id = json["id_token"] as? String else {
            throw Failure.http((response as? HTTPURLResponse)?.statusCode ?? 0)
        }
        return id
    }

    /// Marks an item bought: isBought, boughtBy, server-time boughtAt/updatedAt; only if it exists.
    static func markBought(householdId: String, listId: String, itemId: String) async throws {
        guard let c = SharedCredentials.load() else { throw Failure.notSignedIn }
        let token = try await idToken(c)
        let base = c.emulatorHost.map { "http://\($0):8080" } ?? "https://firestore.googleapis.com"
        let root = "projects/\(c.projectId)/databases/(default)/documents"
        let name = "\(root)/households/\(householdId)/lists/\(listId)/items/\(itemId)"
        let body: [String: Any] = [
            "writes": [[
                "update": ["name": name, "fields": [
                    "isBought": ["booleanValue": true],
                    "boughtBy": ["stringValue": c.uid],
                ]],
                "updateMask": ["fieldPaths": ["isBought", "boughtBy", "restocked"]],
                "updateTransforms": [
                    ["fieldPath": "boughtAt", "setToServerValue": "REQUEST_TIME"],
                    ["fieldPath": "updatedAt", "setToServerValue": "REQUEST_TIME"],
                ],
                "currentDocument": ["exists": true],
            ]],
        ]
        var request = URLRequest(url: URL(string: "\(base)/v1/\(root):commit")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (_, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw Failure.http(status) }
    }
}
