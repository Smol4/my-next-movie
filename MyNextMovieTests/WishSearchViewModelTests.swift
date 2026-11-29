import Foundation
import Testing

@testable import MyNextMovie

@MainActor
struct WishSearchViewModelTests {
    @Test func searchesWithValidatedFilters() async {
        var received: MovieFilters?
        let model = WishSearchViewModel(parseWish: { _ in
            MovieFilters(genreIds: [-1, genreIdAction], fromYear: 1999, toYear: 1990,
                         people: [], keywords: [], title: "")
        }, searchByFilters: {
            received = $0
            return testMovies
        }, searchByText: { _, _ in [] }, currentYear: 2026)
        model.wish = "Action from the 90s"
        await model.search()
        #expect(received?.genreIds == [genreIdAction])
        #expect(received?.fromYear == 1990)
        #expect(model.movies == testMovies)
        #expect(!model.isPlainSearch)
    }

    @Test func fallsBackToTextWhenAIIsUnavailable() async {
        var input = ""
        let model = WishSearchViewModel(
            parseWish: { _ in throw NoConnection() },
            searchByFilters: { _ in [] },
            searchByText: { query, genre in
                input = query
                return filterMovies(testMovies, query: query, genreId: genre)
            }
        )
        model.wish = "  matrix  "
        await model.search()
        #expect(model.state == .loaded)
        #expect(model.isPlainSearch)
        #expect(input == "matrix")
        #expect(model.movies.first?.id == 603)
    }

    @Test func emptyWishDoesNothingAndLookupFailureIsShown() async {
        let model = WishSearchViewModel(
            parseWish: { _ in noMovieFilters }, searchByFilters: { _ in [] },
            searchByText: { _, _ in throw NoConnection() }
        )
        await model.search()
        #expect(model.state == .idle)
        model.wish = "Matrix"
        await model.search()
        #expect(model.state == .failed)
        #expect(model.errorMessage == "No connection")
    }
}
