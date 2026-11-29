import Foundation
import Observation

@Observable
final class SearchViewModel {
    var query = ""
    var selectedGenreId = noGenreId
    private(set) var state = LoadState.idle
    private(set) var movies: [Movie] = []
    private(set) var errorMessage = ""

    private var generation = 0
    private let searchMovies: MovieSearch

    init(searchMovies: @escaping MovieSearch) {
        self.searchMovies = searchMovies
    }

    func search() async {
        generation += 1
        let request = generation
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let genre = selectedGenreId
        guard !text.isEmpty || genre != noGenreId else {
            movies = []
            state = .idle
            return
        }
        state = .loading
        do {
            let results = try await searchMovies(text, genre)
            guard request == generation, !Task.isCancelled else { return }
            movies = results
            errorMessage = ""
            state = .loaded
        } catch {
            guard request == generation, !Task.isCancelled else { return }
            errorMessage = error.localizedDescription
            state = .failed
        }
    }

    func toggleGenre(_ genreId: Int) {
        selectedGenreId = selectedGenreId == genreId ? noGenreId : genreId
    }
}
