import Testing

@testable import MyNextMovie

@MainActor
struct FilterMoviesTests {
    @Test func emptyQueryAndNoGenreReturnsEveryMovie() {
        #expect(filterMovies(testMovies, query: "", genreId: noGenreId) == testMovies)
    }

    @Test func matchesTitleIgnoringCase() {
        let foundMovies = filterMovies(testMovies, query: "matrix", genreId: noGenreId)
        #expect(titlesOf(foundMovies) == ["The Matrix"])
    }

    @Test func matchesKeywordInOverview() {
        let foundMovies = filterMovies(testMovies, query: "wormhole", genreId: noGenreId)
        #expect(titlesOf(foundMovies) == ["Interstellar"])
    }

    @Test func ignoresDiacritics() {
        let movie = Movie(id: 1, title: "Amélie", overview: "", releaseDate: "", posterPath: nil, voteAverage: 0, genreIds: [])
        #expect(filterMovies([movie], query: "amelie", genreId: noGenreId) == [movie])
    }

    @Test func filtersByGenre() {
        let foundMovies = filterMovies(testMovies, query: "", genreId: genreIdAnimation)
        #expect(titlesOf(foundMovies) == ["Spirited Away"])
    }

    @Test func combinesQueryAndGenre() {
        #expect(filterMovies(testMovies, query: "matrix", genreId: genreIdAnimation).isEmpty)
    }

    @Test func trimsSpacesAroundQuery() {
        let foundMovies = filterMovies(testMovies, query: "  inception ", genreId: noGenreId)
        #expect(titlesOf(foundMovies) == ["Inception"])
    }
}

@MainActor
struct SearchViewModelTests {
    @Test func staysIdleWithoutQueryOrGenre() async {
        let viewModel = SearchViewModel(searchMovies: { _, _ in testMovies })
        viewModel.query = "   "

        await viewModel.search()

        #expect(viewModel.state == .idle)
    }

    @Test func passesTrimmedQueryAndGenreToSearch() async {
        var query = ""
        var genre = noGenreId
        let model = SearchViewModel(searchMovies: {
            query = $0
            genre = $1
            return []
        })
        model.query = " matrix "
        model.selectedGenreId = genreIdAction
        await model.search()
        #expect(query == "matrix")
        #expect(genre == genreIdAction)
        #expect(model.state == .loaded)
        #expect(model.movies.isEmpty)
    }

    @Test func showsErrorWhenSearchFails() async {
        let viewModel = SearchViewModel(searchMovies: { _, _ in throw NoConnection() })
        viewModel.query = "matrix"

        await viewModel.search()

        #expect(viewModel.state == .failed)
        #expect(viewModel.errorMessage == "No connection")
    }

    @Test func togglingSelectedGenreClearsIt() {
        let model = SearchViewModel(searchMovies: { _, _ in [] })
        model.toggleGenre(genreIdAction)
        #expect(model.selectedGenreId == genreIdAction)
        model.toggleGenre(genreIdAction)
        #expect(model.selectedGenreId == noGenreId)
    }
}

private func titlesOf(_ movies: [Movie]) -> [String] {
    var movieTitles: [String] = []
    for movie in movies {
        movieTitles.append(movie.title)
    }
    return movieTitles
}
