import Foundation
import SwiftData
import SwiftUI

struct SavedMoviesView: View {
    @Query(sort: \SavedMovie.savedAt, order: .reverse) private var savedMovies: [SavedMovie]
    let loadDetails: MovieDetailsLoader

    var body: some View {
        NavigationStack {
            Group {
                if savedMovies.isEmpty {
                    ContentUnavailableView(
                        "No saved movies", systemImage: "bookmark",
                        description: Text("Bookmark a movie on its details screen.")
                    )
                } else {
                    MovieGrid(title: "Watch Later", movies: moviesFromSaved(savedMovies))
                }
            }
            .navigationTitle("Saved")
            .navigationDestination(for: Movie.self) { movie in
                MovieDetailView(movie: movie, loadDetails: loadDetails)
            }
        }
    }
}

struct SaveMovieButton: View {
    @Environment(\.modelContext) private var context
    @Query private var savedCopies: [SavedMovie]
    let movie: Movie

    init(movie: Movie) {
        self.movie = movie
        let movieId = movie.id
        _savedCopies = Query(filter: #Predicate<SavedMovie> { $0.movieId == movieId })
    }

    var body: some View {
        Button {
            toggleSavedMovie(context, movie)
        } label: {
            Label(
                savedCopies.isEmpty ? "Save movie" : "Remove saved movie",
                systemImage: savedCopies.isEmpty ? "bookmark" : "bookmark.fill"
            )
        }
    }
}
