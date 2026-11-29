import SwiftUI

struct SignInView: View {
    @Bindable var viewModel: AccountViewModel

    var body: some View {
        Form {
            Section("Account") {
                TextField("Email", text: $viewModel.email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField("Password", text: $viewModel.password)
                    .textContentType(.password)
            }
            Button("Sign In") { Task { await viewModel.signIn() } }
                .disabled(!viewModel.canSignIn)
            Button("Create Account") { Task { await viewModel.signUp() } }
                .disabled(!viewModel.canSignUp)
            if viewModel.state == .loading { ProgressView() }
            if viewModel.isWaitingForEmailConfirmation {
                Text("Confirm your email, then sign in.")
            }
            if viewModel.state == .failed {
                Text(viewModel.errorMessage).foregroundStyle(.red)
            }
        }
    }
}
