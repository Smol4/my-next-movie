import Foundation
import SwiftData

@MainActor
func syncSavedMovies(_ context: ModelContext, cloud: SavedMoviesCloud) async throws {
    try await removeMoviesFromCloud(context, cloud: cloud)
    let remote = try await cloud.fetchMovies()
    try reconcileCloudMovies(context, remote: remote)
    try await sendMoviesToCloud(context, cloud: cloud)
}

@MainActor
private func removeMoviesFromCloud(_ context: ModelContext, cloud: SavedMoviesCloud) async throws {
    let ids = try context.fetch(FetchDescriptor<RemovedSavedMovie>()).map(\.movieId)
    for id in ids {
        guard !fetchRemovedSavedMovies(context, movieId: id).isEmpty else { continue }
        try await cloud.removeMovie(id)
        for mark in fetchRemovedSavedMovies(context, movieId: id) {
            context.delete(mark)
        }
        if let saved = fetchSavedMovies(context, movieId: id).first {
            saved.isInCloud = false
        }
        try context.save()
    }
}

private func reconcileCloudMovies(_ context: ModelContext, remote: [CloudSavedMovie]) throws {
    let remoteIds = Set(remote.map(\.id))
    for saved in try context.fetch(FetchDescriptor<SavedMovie>()) {
        if saved.isInCloud && !remoteIds.contains(saved.movieId) {
            context.delete(saved)
        }
    }
    for item in remote {
        guard fetchRemovedSavedMovies(context, movieId: item.id).isEmpty else { continue }
        if let saved = fetchSavedMovies(context, movieId: item.id).first {
            saved.isInCloud = true
        } else {
            context.insert(SavedMovie(movie: movieFromCloud(item), savedAt: item.savedAt, isInCloud: true))
        }
    }
    try context.save()
}

@MainActor
private func sendMoviesToCloud(_ context: ModelContext, cloud: SavedMoviesCloud) async throws {
    let descriptor = FetchDescriptor<SavedMovie>(predicate: #Predicate { $0.isInCloud == false })
    let pending = try context.fetch(descriptor).map(cloudMovieFromSaved)
    guard !pending.isEmpty else { return }
    try await cloud.uploadMovies(pending)
    for item in pending {
        if let saved = fetchSavedMovies(context, movieId: item.id).first {
            saved.isInCloud = true
        } else if fetchRemovedSavedMovies(context, movieId: item.id).isEmpty {
            context.insert(RemovedSavedMovie(movieId: item.id))
        }
    }
    try context.save()
}

func cloudMovieFromSaved(_ savedMovie: SavedMovie) -> CloudSavedMovie {
    let movie = movieFromSaved(savedMovie)
    return CloudSavedMovie(
        id: movie.id, title: movie.title, overview: movie.overview, releaseDate: movie.releaseDate,
        posterPath: movie.posterPath, voteAverage: movie.voteAverage, genreIds: movie.genreIds,
        savedAt: savedMovie.savedAt
    )
}

func movieFromCloud(_ cloudMovie: CloudSavedMovie) -> Movie {
    Movie(
        id: cloudMovie.id, title: cloudMovie.title, overview: cloudMovie.overview,
        releaseDate: cloudMovie.releaseDate, posterPath: cloudMovie.posterPath,
        voteAverage: cloudMovie.voteAverage, genreIds: cloudMovie.genreIds
    )
}
