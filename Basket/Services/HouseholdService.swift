import FirebaseFunctions
import Foundation

/// Calls the household Cloud Functions (functions/src/household.ts).
enum HouseholdService {
    private struct Empty: Encodable, Sendable {}
    private struct CreateRequest: Encodable, Sendable { let name: String }
    private struct JoinRequest: Encodable, Sendable { let code: String }
    private struct HouseholdResponse: Decodable, Sendable { let householdId: String }

    private static var functions: Functions { Functions.functions(region: AppConfig.firebaseRegion) }

    @discardableResult
    static func createHousehold(name: String = "Home") async throws -> String {
        let callable: Callable<CreateRequest, HouseholdResponse> = functions.httpsCallable("createHousehold")
        return try await callable.call(CreateRequest(name: name)).householdId
    }

    static func createInvite() async throws -> Invite {
        let callable: Callable<Empty, Invite> = functions.httpsCallable("createInvite")
        return try await callable.call(Empty())
    }

    private struct EnsureResponse: Decodable, Sendable { let added: Int }

    static func ensureCatalog() async throws {
        let callable: Callable<Empty, EnsureResponse> = functions.httpsCallable("ensureCatalog")
        _ = try await callable.call(Empty())
    }

    private struct TestResponse: Decodable, Sendable { let sent: Int }
    private struct DeleteResponse: Decodable, Sendable { let deleted: Bool }

    static func deleteAccount() async throws {
        let callable: Callable<Empty, DeleteResponse> = functions.httpsCallable("deleteAccount")
        _ = try await callable.call(Empty())
    }

    static func sendTestNotification() async throws {
        let callable: Callable<Empty, TestResponse> = functions.httpsCallable("sendTestNotification")
        _ = try await callable.call(Empty())
    }

    @discardableResult
    static func join(code: String) async throws -> String {
        let callable: Callable<JoinRequest, HouseholdResponse> = functions.httpsCallable("joinHousehold")
        return try await callable.call(JoinRequest(code: code)).householdId
    }
}

/// Turns any error into one short, friendly sentence for the screen.
enum FriendlyError {
    static func message(_ error: Error) -> String {
        let ns = error as NSError
        if ns.domain == FunctionsErrorDomain,
           let code = FunctionsErrorCode(rawValue: ns.code) {
            switch code {
            case .unavailable:
                return String(localized: "No connection right now. Try again in a moment.")
            case .internal, .unknown:
                return String(localized: "Something went wrong. Please try again.")
            default:
                // Server messages are already written for people (household.ts).
                return ns.localizedDescription
            }
        }
        if ns.domain == NSURLErrorDomain {
            return String(localized: "No connection right now. Try again in a moment.")
        }
        return String(localized: "Something went wrong. Please try again.")
    }
}
