import AuthenticationServices
import CryptoKit
import FirebaseAuth
import Foundation

/// Sign in with Apple → Firebase Auth, with a one-time nonce (docs/05-architecture.md).
@MainActor
final class AppleSignIn {
    private var currentNonce: String?

    func prepare(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = Self.randomNonce()
        currentNonce = nonce
        request.requestedScopes = [.fullName]
        request.nonce = Self.sha256(nonce)
    }

    /// Signs in to Firebase. Returns the given name Apple shared (first sign-in only), if any.
    func complete(_ result: Result<ASAuthorization, Error>) async throws -> String? {
        let authorization = try result.get()
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = credential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8),
              let nonce = currentNonce
        else { throw URLError(.userAuthenticationRequired) }

        let firebaseCredential = OAuthProvider.appleCredential(withIDToken: idToken,
                                                               rawNonce: nonce,
                                                               fullName: credential.fullName)
        try await Self.signIn(with: firebaseCredential)
        currentNonce = nil
        return credential.fullName?.givenName
    }

    nonisolated private static func signIn(with credential: AuthCredential) async throws {
        _ = try await Auth.auth().signIn(with: credential)
    }

    private static func randomNonce(length: Int = 32) -> String {
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var generator = SystemRandomNumberGenerator()
        return String((0..<length).map { _ in charset.randomElement(using: &generator)! })
    }

    private static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
