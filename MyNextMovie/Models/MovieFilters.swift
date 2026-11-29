import Foundation

nonisolated struct MovieFilters: Codable, Equatable {
    let genreIds: [Int]
    let fromYear: Int
    let toYear: Int
    let people: [String]
    let keywords: [String]
    let title: String
}

let noYear = 0
let earliestMovieYear = 1880
let yearsAheadOfToday = 5
let maxFilterValues = 3
let noMovieFilters = MovieFilters(genreIds: [], fromYear: 0, toYear: 0, people: [], keywords: [], title: "")

func yearOfToday() -> Int {
    Calendar.current.component(.year, from: .now)
}

func validatedFilters(_ filters: MovieFilters, currentYear: Int) -> MovieFilters {
    let allowedYears = earliestMovieYear...max(earliestMovieYear, currentYear + yearsAheadOfToday)
    var from = allowedYears.contains(filters.fromYear) ? filters.fromYear : noYear
    var to = allowedYears.contains(filters.toYear) ? filters.toYear : noYear
    if from != noYear && to != noYear && from > to {
        swap(&from, &to)
    }
    var seen = Set<Int>()
    let genres = filters.genreIds.filter {
        positionInGenreTable($0) != genreNotInTable && seen.insert($0).inserted
    }
    return MovieFilters(
        genreIds: Array(genres.prefix(maxFilterValues)), fromYear: from, toYear: to,
        people: filterNames(filters.people), keywords: filterNames(filters.keywords),
        title: filters.title.trimmingCharacters(in: .whitespacesAndNewlines)
    )
}

private func filterNames(_ names: [String]) -> [String] {
    var seen = Set<String>()
    let unique = names.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter {
        !$0.isEmpty && seen.insert($0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)).inserted
    }
    return Array(unique.prefix(maxFilterValues))
}

func hasAnyFilter(_ filters: MovieFilters) -> Bool {
    !filters.genreIds.isEmpty || filters.fromYear != noYear || filters.toYear != noYear
        || !filters.people.isEmpty || !filters.keywords.isEmpty || !filters.title.isEmpty
}

func moviesMatchingFilters(_ movies: [Movie], _ filters: MovieFilters) -> [Movie] {
    movies.filter { movie in
        if !filters.genreIds.isEmpty && !filters.genreIds.contains(where: movie.genreIds.contains) { return false }
        if filters.fromYear == noYear && filters.toYear == noYear { return true }
        guard let year = Int(releaseYear(movie)) else { return false }
        return (filters.fromYear == noYear || year >= filters.fromYear)
            && (filters.toYear == noYear || year <= filters.toYear)
    }
}

func yearRangeText(fromYear: Int, toYear: Int) -> String {
    if fromYear == noYear && toYear == noYear { return "" }
    if toYear == noYear { return "\(fromYear) or later" }
    if fromYear == noYear { return "up to \(toYear)" }
    return fromYear == toYear ? String(fromYear) : "\(fromYear)–\(toYear)"
}

func filtersSummary(_ filters: MovieFilters) -> String {
    [filters.title, filters.genreIds.map(genreName).joined(separator: ", "),
     yearRangeText(fromYear: filters.fromYear, toYear: filters.toYear),
     filters.people.joined(separator: ", "), filters.keywords.joined(separator: ", ")]
        .filter { !$0.isEmpty }.joined(separator: textSeparator)
}
