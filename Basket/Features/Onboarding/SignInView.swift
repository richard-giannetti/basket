import AuthenticationServices
import SwiftUI

/// US-1: Sign in with Apple.
struct SignInView: View {
    @Environment(AppSession.self) private var session
    @Environment(\.colorScheme) private var colorScheme
    @State private var apple = AppleSignIn()
    @State private var errorMessage: String?
    @State private var busy = false

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()
            VStack(spacing: Theme.Spacing.m) {
                Image(systemName: "basket")
                    .font(.system(size: 56, weight: .light))
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text(AppConfig.displayName)
                    .font(Theme.titleFont())
                    .foregroundStyle(Theme.textPrimary)
                Text("One shared list. Never buy the same thing twice.")
                    .font(.body)
                    .foregroundStyle(Theme.textPrimary.opacity(0.6))
                    .multilineTextAlignment(.center)
            }
            Spacer()
            VStack(spacing: Theme.Spacing.m) {
                SignInWithAppleButton(.signIn) { request in
                    apple.prepare(request)
                } onCompletion: { result in
                    Task { await finishApple(result) }
                }
                .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                .frame(height: 50)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous))
                .disabled(busy)

                #if DEBUG
                if FirebaseBootstrap.usesEmulator {
                    Button("Continue as test user (simulator only)") {
                        Task { await signInTestUser() }
                    }
                    .font(.subheadline)
                    .frame(minHeight: 44)
                    .disabled(busy)
                }
                #endif

                ErrorText(message: errorMessage)
            }
        }
        .padding(Theme.Spacing.xl)
    }

    private func finishApple(_ result: Result<ASAuthorization, Error>) async {
        if case .failure(let error) = result,
           (error as? ASAuthorizationError)?.code == .canceled { return }
        busy = true
        defer { busy = false }
        do {
            session.suggestedName = try await apple.complete(result)
            errorMessage = nil
        } catch {
            errorMessage = String(localized: "Couldn't sign in with Apple. Please try again.")
        }
    }

    #if DEBUG
    private func signInTestUser() async {
        busy = true
        defer { busy = false }
        do {
            try await session.signInAsTestUser()
            errorMessage = nil
        } catch {
            errorMessage = String(localized: "Is the local test server running? (scripts/emulators.sh)")
        }
    }
    #endif
}
