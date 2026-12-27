import Testing
@testable import Basket

struct AppSessionStageTests {
    private let user = AppUser(displayName: "Sam", householdId: "h1")
    private let household = Household(id: "h1", name: "Home", ownerId: "u1", memberIds: ["u1"])

    private func stage(configured: Bool = true, uid: String? = "u1", userLoaded: Bool = true,
                       user: AppUser?, householdLoaded: Bool = true,
                       household: Household?) -> AppSession.Stage {
        AppSession.stage(configured: configured, uid: uid, userLoaded: userLoaded, user: user,
                         householdLoaded: householdLoaded, household: household)
    }

    @Test func notConfigured() {
        #expect(stage(configured: false, user: user, household: household) == .notConfigured)
    }

    @Test func signedOut() {
        #expect(stage(uid: nil, user: nil, household: nil) == .signedOut)
    }

    @Test func waitsForUserDoc() {
        #expect(stage(userLoaded: false, user: nil, household: nil) == .loading)
    }

    @Test func asksForNameWhenMissingOrBlank() {
        #expect(stage(user: nil, household: nil) == .needsName)
        #expect(stage(user: AppUser(displayName: "  "), household: nil) == .needsName)
    }

    @Test func asksForHousehold() {
        #expect(stage(user: AppUser(displayName: "Sam"), household: nil) == .needsHousehold)
    }

    @Test func waitsForHouseholdDoc() {
        #expect(stage(user: user, householdLoaded: false, household: nil) == .loading)
    }

    @Test func householdGoneOrNotMember() {
        #expect(stage(user: user, household: nil) == .needsHousehold)
        let other = Household(id: "h1", name: "Home", ownerId: "x", memberIds: ["x"])
        #expect(stage(user: user, household: other) == .needsHousehold)
    }

    @Test func ready() {
        #expect(stage(user: user, household: household) == .ready)
    }
}
