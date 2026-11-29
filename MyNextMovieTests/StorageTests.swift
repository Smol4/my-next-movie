import Foundation
import SwiftData
import Testing

@testable import MyNextMovie

@MainActor
func makeTestContainer() throws -> ModelContainer {
    let schema = Schema(storedModelTypes)
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    return try ModelContainer(for: schema, configurations: [configuration])
}

@MainActor
struct StorageTests {
    @Test func toggleSavesThenRemoves() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        let movie = makeMovie(releaseDate: "1999-03-31", posterPath: "/poster.jpg", voteAverage: 8.2, genreIds: [28])
        toggleSavedMovie(context, movie)
        #expect(moviesFromSaved(fetchSavedMovies(context, movieId: movie.id)) == [movie])
        toggleSavedMovie(context, movie)
        #expect(!isMovieSaved(context, movieId: movie.id))
        #expect(fetchRemovedSavedMovies(context, movieId: movie.id).isEmpty)
    }

    @Test func removingSyncedMovieLeavesMark() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        let movie = makeMovie()
        context.insert(SavedMovie(movie: movie, savedAt: .now, isInCloud: true))
        try context.save()
        toggleSavedMovie(context, movie)
        #expect(fetchRemovedSavedMovies(context, movieId: movie.id).count == 1)
        clearSavedMovies(context)
        #expect(fetchRemovedSavedMovies(context, movieId: movie.id).isEmpty)
    }
}

@MainActor
struct SearchHistoryTests {
    @Test func historyTrimsAndMovesRepeatedSearchToTop() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        recordSearch(context, query: "  ", now: Date(timeIntervalSince1970: 0))
        recordSearch(context, query: " Matrix ", now: Date(timeIntervalSince1970: 1))
        recordSearch(context, query: "Alien", now: Date(timeIntervalSince1970: 2))
        #expect(recentSearches(context).map(\.query) == ["Alien", "Matrix"])
        recordSearch(context, query: "matrix", now: Date(timeIntervalSince1970: 3))
        #expect(recentSearches(context).map(\.query) == ["Matrix", "Alien"])
    }

    @Test func historyKeepsTenAndCanBeCleared() throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        for index in 0..<13 {
            recordSearch(context, query: "Film \(index)", now: Date(timeIntervalSince1970: Double(index)))
        }
        #expect(try context.fetchCount(FetchDescriptor<SearchHistoryEntry>()) == 10)
        #expect(recentSearches(context).first?.query == "Film 12")
        clearSearchHistory(context)
        #expect(recentSearches(context).isEmpty)
    }
}

@MainActor
struct ResponseCacheTests {
    @Test func fetchUpdatesCacheAndOfflineUsesLastResponse() async throws {
        let container = try makeTestContainer()
        let context = container.mainContext
        let first = Data([1])
        let second = Data([2])
        #expect(cachedResponseData(context, key: "popular").isEmpty)
        storeCachedResponse(context, key: "popular", data: first)
        let response = try await fetchWithCacheFallback(context, key: "popular") { second }
        #expect(response == second)
        #expect(cachedResponseData(context, key: "popular") == second)
        #expect(try context.fetchCount(FetchDescriptor<CachedResponse>()) == 1)
        let cached = try await fetchWithCacheFallback(context, key: "popular") { throw NoConnection() }
        #expect(cached == second)
    }

    @Test func emptyCacheRethrowsError() async throws {
        let container = try makeTestContainer()
        await #expect(throws: NoConnection.self) {
            try await fetchWithCacheFallback(container.mainContext, key: "missing") { throw NoConnection() }
        }
    }
}
