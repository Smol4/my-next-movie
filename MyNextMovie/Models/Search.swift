import Foundation

func filterMovies(_ movies: [Movie], query: String, genreId: Int) -> [Movie] {
    let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
    return movies.filter { movie in
        (genreId == noGenreId || movie.genreIds.contains(genreId))
            && (text.isEmpty || movieContainsText(movie, text))
    }
}

private func movieContainsText(_ movie: Movie, _ searchedText: String) -> Bool {
    textContains(movie.title, searchedText) || textContains(movie.overview, searchedText)
}

private func textContains(_ fullText: String, _ searchedText: String) -> Bool {
    let comparisonOptions: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
    return fullText.range(of: searchedText, options: comparisonOptions) != nil
}
