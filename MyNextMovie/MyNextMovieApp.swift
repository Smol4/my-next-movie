import Foundation
import SwiftData
import SwiftUI

@main
struct MyNextMovieApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: storedModelTypes)
    }
}

private struct RootView: View {
    @Environment(\.modelContext) private var context

    var body: some View {
        SessionView(
            account: AccountViewModel(
                account: supabaseAccountService,
                syncSavedMovies: { try await syncSavedMovies(context, cloud: supabaseSavedMoviesCloud) },
                clearSavedMovies: { clearSavedMovies(context) }
            )
        )
    }
}

private struct SessionView: View {
    @State private var account: AccountViewModel

    init(account: AccountViewModel) {
        _account = State(initialValue: account)
    }

    var body: some View {
        Group {
            if account.canAccessApp {
                AppTabs(account: account)
            } else if account.isSignedIn {
                ProgressView("Signing out…")
            } else {
                NavigationStack {
                    SignInView(viewModel: account)
                        .navigationTitle("My Next Movie")
                }
            }
        }
        .task { await account.syncSavedMovies() }
    }
}

private struct AppTabs: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query(filter: #Predicate<SavedMovie> { $0.isInCloud == false }) private var pendingSaves: [SavedMovie]
    @Query private var pendingRemovals: [RemovedSavedMovie]
    let account: AccountViewModel

    var body: some View {
        TabView {
            Tab("Movies", systemImage: symbolNameMovies) {
                MovieListView(viewModel: MovieListViewModel(loadMovies: loadPopular), loadDetails: loadDetails)
            }
            Tab("Saved", systemImage: "bookmark") {
                SavedMoviesView(loadDetails: loadDetails)
            }
            Tab("Cinemas", systemImage: "map") {
                NavigationStack {
                    CinemaMapView(viewModel: makeCinemaMapViewModel())
                }
            }
            Tab("Account", systemImage: "person.crop.circle") {
                AccountView(viewModel: account)
            }
            Tab("Search", systemImage: symbolNameSearch, role: .search) {
                SearchView(
                    viewModel: SearchViewModel(searchMovies: searchTMDBMovies),
                    wishViewModel: WishSearchViewModel(
                        parseWish: parseWishWithAI, searchByFilters: searchTMDBMoviesByFilters,
                        searchByText: searchTMDBMovies
                    ),
                    loadDetails: loadDetails
                )
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await account.syncSavedMovies() }
            }
        }
        .onChange(of: pendingSaves.count + pendingRemovals.count) { previous, current in
            if current > previous {
                Task { await account.syncSavedMovies() }
            }
        }
    }

    private func loadPopular() async throws -> [Movie] {
        try await loadPopularMovies(cache: context)
    }

    private func loadDetails(_ movieId: Int) async throws -> MovieDetails {
        try await loadMovieDetails(movieId: movieId, cache: context)
    }
}
