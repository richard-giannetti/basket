import Testing
@testable import Basket

struct InviteCodeTests {
    @Test func normalizesLowercaseAndSpaces() {
        #expect(InviteCode.normalize(" abc 234 ") == "ABC234")
        #expect(InviteCode.normalize("abc-234") == "ABC234")
    }

    @Test func rejectsBadCodes() {
        #expect(InviteCode.normalize("ABC23") == nil)
        #expect(InviteCode.normalize("ABCD10") == nil) // 1 and 0 are never used
        #expect(InviteCode.normalize("ABCDEI") == nil) // nor I
        #expect(InviteCode.normalize("") == nil)
    }

    @Test func displaysInTwoGroups() {
        #expect(InviteCode.display("ABC234") == "ABC 234")
    }
}
