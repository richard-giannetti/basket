import FirebaseAuth
import FirebaseFirestore
import Foundation
import Observation

/// Who is signed in, their user doc and their household, kept live with Firestore listeners.
/// Drives which screen RootView shows.
@MainActor
@Observable
final class AppSession {
    enum Stage: Equatable {
        case notConfigured, loading, signedOut, needsName, needsHousehold, ready
    }

    private(set) var uid: String?
    private(set) var user: AppUser?
    private(set) var household: Household?
    /// Name Apple shared on first sign-in, used to pre-fill the name screen.
    var suggestedName: String?

    private var userLoaded = false
    private var householdLoaded = false
    private var started = false

    @ObservationIgnored private var authHandle: AuthStateDidChangeListenerHandle?
    @ObservationIgnored private var userListener: ListenerRegistration?
    @ObservationIgnored private var householdListener: ListenerRegistration?

    private var db: Firestore { Firestore.firestore() }

    var stage: Stage {
        Self.stage(configured: FirebaseBootstrap.isConfigured, uid: uid,
                   userLoaded: userLoaded, user: user,
                   householdLoaded: householdLoaded, household: household)
    }

    /// Pure so it can be unit-tested.
    nonisolated static func stage(configured: Bool, uid: String?, userLoaded: Bool, user: AppUser?,
                                  householdLoaded: Bool, household: Household?) -> Stage {
        guard configured else { return .notConfigured }
        guard let uid else { return .signedOut }
        guard userLoaded else { return .loading }
        guard let user, !user.displayName.trimmingCharacters(in: .whitespaces).isEmpty else { return .needsName }
        guard user.householdId != nil else { return .needsHousehold }
        guard householdLoaded else { return .loading }
        guard let household, household.memberIds.contains(uid) else { return .needsHousehold }
        return .ready
    }

    func start() {
        guard !started, FirebaseBootstrap.isConfigured else { return }
        started = true
        // Before the first callback we don't know yet whether someone is signed in.
        uid = Auth.auth().currentUser?.uid
        if uid != nil {
            listenToUser()
            WidgetSync.saveCredentials()
            NotificationManager.shared.userChanged(uid: uid)
        }
        authHandle = Auth.auth().addStateDidChangeListener { [weak self] _, firebaseUser in
            let newUid = firebaseUser?.uid
            Task { @MainActor in self?.authChanged(newUid) }
        }
    }

    private func authChanged(_ newUid: String?) {
        guard newUid != uid || (newUid != nil && userListener == nil) else { return }
        stopListening()
        uid = newUid
        if newUid != nil { listenToUser() }
        NotificationManager.shared.userChanged(uid: newUid)
        if newUid != nil { WidgetSync.saveCredentials() }
    }

    private func listenToUser() {
        guard let uid else { return }
        userListener = db.document("users/\(uid)").addSnapshotListener { [weak self] snapshot, error in
            let decoded = (snapshot?.exists == true) ? try? snapshot?.data(as: AppUser.self) : nil
            let failed = error != nil
            Task { @MainActor in self?.userChanged(decoded, failed: failed) }
        }
    }

    private func userChanged(_ newUser: AppUser?, failed: Bool) {
        if failed && userLoaded { return } // keep showing what we had
        user = newUser
        userLoaded = true
        if household?.id != newUser?.householdId || householdListener == nil {
            listenToHousehold(newUser?.householdId)
        }
    }

    private func listenToHousehold(_ householdId: String?) {
        householdListener?.remove()
        householdListener = nil
        household = nil
        householdLoaded = false
        guard let householdId else { return }
        householdListener = db.document("households/\(householdId)").addSnapshotListener { [weak self] snapshot, _ in
            var decoded = (snapshot?.exists == true) ? try? snapshot?.data(as: Household.self) : nil
            decoded?.id = householdId
            Task { @MainActor in
                self?.household = decoded
                self?.householdLoaded = true
            }
        }
    }

    private func stopListening() {
        userListener?.remove()
        householdListener?.remove()
        userListener = nil
        householdListener = nil
        user = nil
        household = nil
        userLoaded = false
        householdLoaded = false
    }

    // MARK: - Actions

    /// Creates or updates `users/{uid}` with the chosen name (works offline).
    /// Notification toggles on the user record (US-9).
    func setPreference(_ key: String, _ value: Bool) {
        guard let uid else { return }
        db.document("users/\(uid)").updateData([key: value])
    }

    func setListMuted(_ listId: String, muted: Bool) {
        guard let uid else { return }
        db.document("users/\(uid)").updateData([
            "mutedListIds": muted ? FieldValue.arrayUnion([listId]) : FieldValue.arrayRemove([listId]),
        ])
    }

    func saveDisplayName(_ name: String) async throws {
        guard let uid else { return }
        let trimmed = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        let ref = db.document("users/\(uid)")
        if user == nil {
            try await ref.setData([
                "displayName": trimmed,
                "householdId": NSNull(),
                "fcmTokens": [String](),
                "notifyOnAdd": true,
                "notifyOnBuy": true,
                "mutedListIds": [String](),
                "createdAt": FieldValue.serverTimestamp(),
            ])
        } else {
            try await ref.updateData(["displayName": trimmed])
            if let household {
                try await db.document("households/\(household.id)")
                    .updateData(["memberNames.\(uid)": trimmed])
            }
        }
    }

    #if DEBUG
    /// Simulator-only test sign-in against the Auth emulator.
    func signInAsTestUser() async throws {
        guard FirebaseBootstrap.usesEmulator else { return }
        try await Self.signInAnonymously()
    }

    nonisolated private static func signInAnonymously() async throws {
        _ = try await Auth.auth().signInAnonymously()
    }
    #endif

    /// US-12. The server removes the user record, membership and sign-in; then this phone forgets them.
    func deleteAccount() async throws {
        guard let uid else { return }
        NotificationManager.shared.forget(uid: uid)
        try await HouseholdService.deleteAccount()
        try? Auth.auth().signOut()
        WidgetSync.signedOut()
    }

    func signOut() {
        if let uid { NotificationManager.shared.forget(uid: uid) }
        try? Auth.auth().signOut()
        WidgetSync.signedOut()
        suggestedName = nil
    }
}
