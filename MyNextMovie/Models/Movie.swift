import Foundation

let tmdbPosterBaseURL = "https://image.tmdb.org/t/p/w500"

let releaseYearLength = 4

let ratingFormat = "%.1f"

let ratingStar = "★"

let textSeparator = " · "

nonisolated struct Movie: Identifiable, Hashable, Codable, Sendable {
    let id: Int
    let title: String
    let overview: String
    let releaseDate: String
    let posterPath: String?
    let voteAverage: Double
    let genreIds: [Int]
}

func releaseYear(_ movie: Movie) -> String {
    guard movie.releaseDate.count >= releaseYearLength else { return "" }
    return String(movie.releaseDate.prefix(releaseYearLength))
}

func formattedRating(_ movie: Movie) -> String {
    String(format: ratingFormat, movie.voteAverage)
}

func ratingWithStar(_ movie: Movie) -> String {
    "\(ratingStar) \(formattedRating(movie))"
}

func yearAndRating(_ movie: Movie) -> String {
    [releaseYear(movie), ratingWithStar(movie)].filter { !$0.isEmpty }.joined(separator: textSeparator)
}

func posterURL(_ movie: Movie) -> URL? {
    let posterPath = movie.posterPath ?? ""
    if posterPath.isEmpty {
        return nil
    }
    return URL(string: tmdbPosterBaseURL + posterPath)
}

func hasPoster(_ movie: Movie) -> Bool {
    return posterURL(movie) != nil
}
