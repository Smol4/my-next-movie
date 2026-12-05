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
        #expect(!model.canAccessApp)
        model.email = "  demo@example.com "
        model.password = "secret"
        await model.signIn()
        #expect(receivedEmail == "demo@example.com")
        #expect(model.canAccessApp)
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
        #expect(!model.canAccessApp)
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
        #expect(model.canAccessApp)
        await model.signOut()
        #expect(events == ["sync", "sign out", "clear"])
        #expect(!model.canAccessApp)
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
    @Test func failedSignInKeepsTheAppLocked() async {
        let service = AccountService(
            signedInEmail: { "" }, signIn: { _, _ in throw NoConnection() },
            signUp: { _, _ in "" }, signOut: {}
        )
        let model = AccountViewModel(account: service, syncSavedMovies: {}, clearSavedMovies: {})
        model.email = "demo@example.com"
        model.password = "secret"

        await model.signIn()

        #expect(!model.canAccessApp)
        #expect(model.state == .failed)
    }

    @Test func signingOutLocksTheAppBeforeTheRequestFinishes() async {
        var finishSignOut: CheckedContinuation<Void, Never>?
        var notifyStarted: CheckedContinuation<Void, Never>?
        let service = AccountService(
            signedInEmail: { "demo@example.com" }, signIn: { _, _ in "" },
            signUp: { _, _ in "" }, signOut: {
                await withCheckedContinuation { continuation in
                    finishSignOut = continuation
                    notifyStarted?.resume()
                }
            }
        )
        let model = AccountViewModel(account: service, syncSavedMovies: {}, clearSavedMovies: {})
        let signOutTask = Task { await model.signOut() }
        await withCheckedContinuation { continuation in
            if finishSignOut == nil {
                notifyStarted = continuation
            } else {
                continuation.resume()
            }
        }

        #expect(!model.canAccessApp)
        finishSignOut?.resume()
        await signOutTask.value
        #expect(!model.isSignedIn)
    }
}
