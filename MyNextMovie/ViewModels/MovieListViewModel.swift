import Foundation
import Observation

@Observable
final class MovieListViewModel {
    private(set) var state = LoadState.idle
    private(set) var movies: [Movie] = []
    private(set) var errorMessage = ""

    private let loadMovies: MovieLoader

    init(loadMovies: @escaping MovieLoader) {
        self.loadMovies = loadMovies
    }

    func loadIfNeeded() async {
        if state == .idle {
            await load()
        }
    }

    func load() async {
        state = .loading
        do {
            movies = try await loadMovies()
            state = .loaded
        } catch {
            errorMessage = error.localizedDescription
            state = .failed
        }
    }
}
