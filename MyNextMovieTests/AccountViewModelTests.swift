import Foundation
import Testing

@testable import MyNextMovie

@MainActor
struct AccountViewModelTests {
    @Test func signInTrimsEmailClearsPasswordAndSyncs() async {
        var receivedEmail = ""
        var synchronizations = 0
        let service = AccountService(
            signedInEmail: { "" }, signIn: { email, _ in
                receivedEmail = email
                return email
            }, signUp: { _, _ in "" }, signOut: {}
        )
        let model = AccountViewModel(account: service, syncSavedMovies: { synchronizations += 1 }, clearSavedMovies: {})
        #expect(!model.isSignedIn)
        model.email = "  demo@example.com "
        model.password = "secret"
        await model.signIn()
        #expect(receivedEmail == "demo@example.com")
        #expect(model.isSignedIn)
        #expect(model.password.isEmpty)
        #expect(synchronizations == 1)
    }

    @Test func signUpWaitsForConfirmation() async {
        let service = AccountService(signedInEmail: { "" }, signIn: { _, _ in "" }, signUp: { _, _ in "" }, signOut: {})
        let model = AccountViewModel(account: service, syncSavedMovies: {}, clearSavedMovies: {})
        model.email = "demo@example.com"
        model.password = "123"
        #expect(model.canSignIn)
        #expect(!model.canSignUp)
        model.password = "longer"
        await model.signUp()
        #expect(model.isWaitingForEmailConfirmation)
        #expect(!model.isSignedIn)
    }

    @Test func signOutSyncsFirstThenClears() async {
        var events: [String] = []
        let service = AccountService(
            signedInEmail: { "demo@example.com" }, signIn: { _, _ in "" }, signUp: { _, _ in "" },
            signOut: { events.append("sign out") }
        )
        let model = AccountViewModel(
            account: service, syncSavedMovies: { events.append("sync") }, clearSavedMovies: { events.append("clear") }
        )
        #expect(model.isSignedIn)
        await model.signOut()
        #expect(events == ["sync", "sign out", "clear"])
        #expect(!model.isSignedIn)
    }

    @Test func canSignOutWhileOffline() async {
        var signedOut = false
        let service = AccountService(
            signedInEmail: { "demo@example.com" }, signIn: { _, _ in "" },
            signUp: { _, _ in "" }, signOut: { signedOut = true }
        )
        let model = AccountViewModel(
            account: service, syncSavedMovies: { throw NoConnection() }, clearSavedMovies: {}
        )
        await model.signOut()
        #expect(signedOut)
        #expect(!model.isSignedIn)
    }
}
