import Foundation
import SwiftData

let maxSearchHistoryCount = 10

func fetchSavedMovies(_ context: ModelContext, movieId: Int) -> [SavedMovie] {
    (try? context.fetch(FetchDescriptor<SavedMovie>(predicate: #Predicate { $0.movieId == movieId }))) ?? []
}

func fetchRemovedSavedMovies(_ context: ModelContext, movieId: Int) -> [RemovedSavedMovie] {
    (try? context.fetch(FetchDescriptor<RemovedSavedMovie>(predicate: #Predicate { $0.movieId == movieId }))) ?? []
}

func isMovieSaved(_ context: ModelContext, movieId: Int) -> Bool {
    !fetchSavedMovies(context, movieId: movieId).isEmpty
}

func toggleSavedMovie(_ context: ModelContext, _ movie: Movie, now: Date = .now) {
    if let saved = fetchSavedMovies(context, movieId: movie.id).first {
        if saved.isInCloud {
            context.insert(RemovedSavedMovie(movieId: movie.id))
        }
        context.delete(saved)
    } else {
        for removal in fetchRemovedSavedMovies(context, movieId: movie.id) {
            context.delete(removal)
        }
        context.insert(SavedMovie(movie: movie, savedAt: now))
    }
    try? context.save()
}

func clearSavedMovies(_ context: ModelContext) {
    for movie in (try? context.fetch(FetchDescriptor<SavedMovie>())) ?? [] {
        context.delete(movie)
    }
    for removal in (try? context.fetch(FetchDescriptor<RemovedSavedMovie>())) ?? [] {
        context.delete(removal)
    }
    try? context.save()
}

func movieFromSaved(_ savedMovie: SavedMovie) -> Movie {
    Movie(
        id: savedMovie.movieId, title: savedMovie.title, overview: savedMovie.overview,
        releaseDate: savedMovie.releaseDate, posterPath: savedMovie.posterPath,
        voteAverage: savedMovie.voteAverage, genreIds: savedMovie.genreIds
    )
}

func moviesFromSaved(_ savedMovies: [SavedMovie]) -> [Movie] {
    savedMovies.map(movieFromSaved)
}

func recordSearch(_ context: ModelContext, query: String, now: Date = .now) {
    let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { return }
    var descriptors = FetchDescriptor<SearchHistoryEntry>(sortBy: [SortDescriptor(\.searchedAt, order: .reverse)])
    if let existing = (try? context.fetch(descriptors))?.first(where: {
        $0.query.compare(text, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }) {
        existing.searchedAt = now
    } else {
        context.insert(SearchHistoryEntry(query: text, searchedAt: now))
    }
    try? context.save()
    descriptors.fetchOffset = maxSearchHistoryCount
    for entry in (try? context.fetch(descriptors)) ?? [] {
        context.delete(entry)
    }
    try? context.save()
}

func recentSearches(_ context: ModelContext) -> [SearchHistoryEntry] {
    var descriptor = FetchDescriptor<SearchHistoryEntry>(sortBy: [SortDescriptor(\.searchedAt, order: .reverse)])
    descriptor.fetchLimit = maxSearchHistoryCount
    return (try? context.fetch(descriptor)) ?? []
}

func clearSearchHistory(_ context: ModelContext) {
    for entry in (try? context.fetch(FetchDescriptor<SearchHistoryEntry>())) ?? [] {
        context.delete(entry)
    }
    try? context.save()
}

private func cachedResponse(_ context: ModelContext, key: String) -> CachedResponse? {
    (try? context.fetch(FetchDescriptor<CachedResponse>(predicate: #Predicate { $0.key == key })))?.first
}

func storeCachedResponse(_ context: ModelContext, key: String, data: Data, now: Date = .now) {
    if let response = cachedResponse(context, key: key) {
        response.data = data
        response.fetchedAt = now
    } else {
        context.insert(CachedResponse(key: key, data: data, fetchedAt: now))
    }
    try? context.save()
}

func cachedResponseData(_ context: ModelContext, key: String) -> Data {
    cachedResponse(context, key: key)?.data ?? Data()
}

@MainActor
func fetchWithCacheFallback(
    _ context: ModelContext, key: String, fetch: @MainActor () async throws -> Data
) async throws -> Data {
    do {
        let data = try await fetch()
        storeCachedResponse(context, key: key, data: data)
        return data
    } catch {
        try Task.checkCancellation()
        let data = cachedResponseData(context, key: key)
        guard !data.isEmpty else { throw error }
        return data
    }
}
