import Testing
@testable import Basket

struct AppConfigTests {
    @Test func displayNameIsSet() {
        #expect(!AppConfig.displayName.isEmpty)
    }

    @Test func regionMatchesPRD() {
        #expect(AppConfig.firebaseRegion == "europe-west1")
    }
}
