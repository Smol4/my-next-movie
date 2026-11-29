import Foundation
import SwiftData
import SwiftUI

private let searchDelayAfterTyping = Duration.milliseconds(300)

private let searchInputKeySeparator = "|"

struct SearchView: View {
    @State private var viewModel: SearchViewModel

    @Environment(\.modelContext) private var context
    @Query(sort: \SearchHistoryEntry.searchedAt, order: .reverse) private var history: [SearchHistoryEntry]
    @State private var isShowingAIResults = false
    @State private var wishViewModel: WishSearchViewModel
    private let loadDetails: MovieDetailsLoader
    init(
        viewModel: SearchViewModel,
        wishViewModel: WishSearchViewModel = WishSearchViewModel(
            parseWish: parseWishWithAI, searchByFilters: searchTMDBMoviesByFilters,
            searchByText: searchTMDBMovies
        ),
        loadDetails: @escaping MovieDetailsLoader = { _ in emptyMovieDetails }
    ) {
        self.loadDetails = loadDetails
        _wishViewModel = State(initialValue: wishViewModel)
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                genreFilter
                if isShowingAIResults {
                    aiContent.frame(maxHeight: .infinity)
                } else {
                    if !viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button("Ask AI", systemImage: symbolNameWish, action: askAI)
                            .buttonStyle(.bordered)
                            .padding(.vertical, spacingSmall)
                            .disabled(wishViewModel.state == .loading)
                    }
                    content.frame(maxHeight: .infinity)
                }
            }
            .navigationTitle("Search")
            .searchable(text: $viewModel.query, prompt: "Title or keyword")
            .navigationDestination(for: Movie.self) { movie in MovieDetailView(movie: movie, loadDetails: loadDetails) }
            .onSubmit(of: .search, askAI)
            .onChange(of: viewModel.query) { isShowingAIResults = false }
            .onChange(of: viewModel.selectedGenreId) { isShowingAIResults = false }
            .task(id: searchInputKey(viewModel.query, viewModel.selectedGenreId)) {
                await searchAfterPause()
            }
        }
    }

    private func askAI() {
        guard wishViewModel.state != .loading else { return }
        wishViewModel.wish = String(viewModel.query.prefix(200))
        guard wishViewModel.canSearch else { return }
        recordSearch(context, query: viewModel.query)
        isShowingAIResults = true
        Task { await wishViewModel.search() }
    }

    private var aiContent: some View {
        VStack {
            let summary = wishViewModel.isPlainSearch ? wishViewModel.plainSearchReason : filtersSummary(wishViewModel.filters)
            if !summary.isEmpty {
                Text(summary).font(.caption).foregroundStyle(.secondary).padding(.horizontal)
            }
            switch wishViewModel.state {
            case .idle, .loading:
                ProgressView().frame(maxHeight: .infinity)
            case .loaded:
                SearchResults(movies: wishViewModel.movies, query: wishViewModel.wish)
            case .failed:
                ErrorView(title: "Search failed", message: wishViewModel.errorMessage) {
                    Task { await wishViewModel.search() }
                }
            }
        }
    }

    private var genreFilter: some View {
        GenreFilter(selectedGenreId: viewModel.selectedGenreId, toggleGenre: viewModel.toggleGenre)
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle:
            if history.isEmpty {
                ContentUnavailableView(
                    "Find a movie", systemImage: symbolNameSearch,
                    description: Text("Search by title or keyword, or pick a genre.")
                )
            } else {
                List {
                    Section {
                        ForEach(Array(history.prefix(maxSearchHistoryCount))) { item in
                            Button(item.query, systemImage: "clock") {
                                viewModel.query = item.query
                                recordSearch(context, query: item.query)
                            }
                        }
                    } header: {
                        HStack {
                            Text("Recent searches")
                            Spacer()
                            Button("Clear") { clearSearchHistory(context) }
                        }
                    }
                }
                .listStyle(.plain)
            }
        case .loading:
            ProgressView()
        case .loaded:
            SearchResults(movies: viewModel.movies, query: viewModel.query)
        case .failed:
            ErrorView(title: "Search failed", message: viewModel.errorMessage) {
                Task { await viewModel.search() }
            }
        }
    }

    private func searchAfterPause() async {
        try? await Task.sleep(for: searchDelayAfterTyping)
        if Task.isCancelled {
            return
        }
        await viewModel.search()
    }
}

private func searchInputKey(_ query: String, _ selectedGenreId: Int) -> String {
    return String(selectedGenreId) + searchInputKeySeparator + query
}

private struct GenreFilter: View {
    let selectedGenreId: Int
    let toggleGenre: (Int) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: spacingSmall) {
                ForEach(genreTable) { genreFilterChip($0.id) }
            }
            .padding(.horizontal)
            .padding(.vertical, spacingSmall)
        }
    }

    private func genreFilterChip(_ genreId: Int) -> some View {
        Button {
            toggleGenre(genreId)
        } label: {
            GenreChip(genreId: genreId, isSelected: genreId == selectedGenreId)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    SearchView(viewModel: SearchViewModel(searchMovies: searchTMDBMovies), loadDetails: fetchMovieDetails)
        .modelContainer(for: storedModelTypes, inMemory: true)
}
