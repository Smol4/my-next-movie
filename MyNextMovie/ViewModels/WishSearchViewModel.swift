import Foundation
import Observation

@Observable
final class WishSearchViewModel {
    var wish = ""
    private(set) var state = LoadState.idle
    private(set) var movies: [Movie] = []
    private(set) var errorMessage = ""
    private(set) var filters = noMovieFilters
    private(set) var plainSearchReason = ""

    private let parseWish: MovieWishParser
    private let searchByFilters: FilteredMovieSearch
    private let searchByText: MovieSearch
    private let currentYear: Int

    init(parseWish: @escaping MovieWishParser, searchByFilters: @escaping FilteredMovieSearch,
         searchByText: @escaping MovieSearch, currentYear: Int = yearOfToday()) {
        self.parseWish = parseWish
        self.searchByFilters = searchByFilters
        self.searchByText = searchByText
        self.currentYear = currentYear
    }

    var isPlainSearch: Bool { !plainSearchReason.isEmpty }
    var canSearch: Bool { state != .loading && !trimmedWish.isEmpty }

    private var trimmedWish: String {
        wish.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func search() async {
        guard canSearch else { return }
        let text = String(trimmedWish.prefix(200))
        filters = noMovieFilters
        plainSearchReason = ""
        movies = []
        errorMessage = ""
        state = .loading

        do {
            filters = try await validatedFilters(parseWish(text), currentYear: currentYear)
            if !hasAnyFilter(filters) {
                plainSearchReason = "No filters found. Searching by title."
            }
        } catch {
            plainSearchReason = "\(error.localizedDescription) Searching by title."
        }

        do {
            if isPlainSearch {
                movies = try await searchByText(text, noGenreId)
            } else {
                movies = try await searchByFilters(filters)
            }
            state = .loaded
        } catch {
            errorMessage = error.localizedDescription
            state = .failed
        }
    }
}
