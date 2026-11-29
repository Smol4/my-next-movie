import Foundation
import SwiftData
import Testing

@testable import MyNextMovie

@MainActor
struct SavedMoviesSyncTests {
    @Test func offlineChangesAreRetriedAndSentOnce() async throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        let movie = makeMovie(releaseDate: "1999-03-31", voteAverage: 8.2, genreIds: [28])
        let cloud = FakeCloud()
        cloud.isOffline = true
        toggleSavedMovie(context, movie)

        await #expect(throws: NoConnection.self) { try await syncSavedMovies(context, cloud: cloud.service) }
        #expect(cloud.movies.isEmpty)
        cloud.isOffline = false
        try await syncSavedMovies(context, cloud: cloud.service)
        try await syncSavedMovies(context, cloud: cloud.service)
        #expect(cloud.uploads == 1)
        let uploaded = try #require(cloud.movies.first)
        #expect(movieFromCloud(uploaded) == movie)

        toggleSavedMovie(context, movie)
        try await syncSavedMovies(context, cloud: cloud.service)
        #expect(cloud.movies.isEmpty)
        #expect(fetchRemovedSavedMovies(context, movieId: movie.id).isEmpty)
    }

    @Test func changesOnAnotherDeviceAreReconciled() async throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        let movie = makeMovie()
        let cloud = FakeCloud()
        cloud.movies = [cloudMovieFromSaved(SavedMovie(movie: movie, savedAt: .now))]
        try await syncSavedMovies(context, cloud: cloud.service)
        #expect(isMovieSaved(context, movieId: movie.id))
        cloud.movies = []
        try await syncSavedMovies(context, cloud: cloud.service)
        #expect(!isMovieSaved(context, movieId: movie.id))
    }
}

@MainActor
private final class FakeCloud {
    var movies: [CloudSavedMovie] = []
    var isOffline = false
    var uploads = 0

    var service: SavedMoviesCloud {
        SavedMoviesCloud(fetchMovies: {
            if self.isOffline { throw NoConnection() }
            return self.movies
        }, uploadMovies: {
            self.uploads += 1
            self.movies.append(contentsOf: $0)
        }, removeMovie: { id in
            self.movies.removeAll { $0.id == id }
        })
    }
}
