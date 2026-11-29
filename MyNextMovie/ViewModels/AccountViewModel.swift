import Foundation
import Observation

@Observable
final class AccountViewModel {
    var email = ""
    var password = ""
    private(set) var signedInEmail: String
    private(set) var state = LoadState.idle
    private(set) var errorMessage = ""
    private(set) var isWaitingForEmailConfirmation = false
    private(set) var syncState = LoadState.idle
    private(set) var syncErrorMessage = ""

    private let account: AccountService
    private let sync: () async throws -> Void
    private let clear: @MainActor () -> Void
    private var syncTask: Task<Void, Never>?
    private var syncAgain = false

    init(account: AccountService, syncSavedMovies: @escaping () async throws -> Void,
         clearSavedMovies: @escaping @MainActor () -> Void) {
        self.account = account
        sync = syncSavedMovies
        clear = clearSavedMovies
        signedInEmail = account.signedInEmail()
    }

    var isSignedIn: Bool { !signedInEmail.isEmpty }

    var canSignIn: Bool {
        state != .loading && !trimmedEmail.isEmpty && !password.isEmpty
    }

    var canSignUp: Bool {
        canSignIn && password.count >= minimumPasswordLength
    }

    private var trimmedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func signIn() async {
        guard canSignIn else { return }
        await submit(account.signIn)
    }

    func signUp() async {
        guard canSignUp else { return }
        await submit(account.signUp)
    }

    private func submit(_ request: AccountRequest) async {
        state = .loading
        errorMessage = ""
        isWaitingForEmailConfirmation = false
        do {
            signedInEmail = try await request(trimmedEmail, password)
            password = ""
            isWaitingForEmailConfirmation = signedInEmail.isEmpty
            state = .loaded
            await syncSavedMovies()
        } catch {
            errorMessage = error.localizedDescription
            state = .failed
        }
    }

    func syncSavedMovies() async {
        guard isSignedIn else { return }
        if let syncTask {
            syncAgain = true
            await syncTask.value
            return
        }
        let task = Task {
            repeat {
                syncAgain = false
                syncState = .loading
                syncErrorMessage = ""
                do {
                    try await sync()
                    syncState = .loaded
                } catch {
                    syncErrorMessage = error.localizedDescription
                    syncState = .failed
                }
            } while syncAgain && isSignedIn
        }
        syncTask = task
        await task.value
        syncTask = nil
    }

    func signOut() async {
        guard isSignedIn, state != .loading else { return }
        state = .loading
        await syncSavedMovies()
        guard syncState != .failed else {
            errorMessage = syncErrorMessage
            state = .failed
            return
        }
        do {
            try await account.signOut()
            signedInEmail = ""
            syncState = .idle
            clear()
            state = .idle
        } catch {
            errorMessage = error.localizedDescription
            state = .failed
        }
    }
}
