import SwiftUI

struct AccountView: View {
    let viewModel: AccountViewModel

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isSignedIn {
                    Form {
                        LabeledContent("Email", value: viewModel.signedInEmail)
                        Button("Sync Saved Movies") { Task { await viewModel.syncSavedMovies() } }
                            .disabled(viewModel.syncState == .loading || viewModel.state == .loading)
                        if viewModel.syncState == .loading { ProgressView() }
                        if viewModel.syncState == .loaded { Text("Saved movies are up to date.") }
                        if viewModel.syncState == .failed {
                            Text(viewModel.syncErrorMessage).foregroundStyle(.red)
                        }
                        Button("Sign Out", role: .destructive) { Task { await viewModel.signOut() } }
                            .disabled(viewModel.state == .loading)
                    }
                } else {
                    SignInView(viewModel: viewModel)
                }
            }
            .navigationTitle("Account")
        }
    }
}
