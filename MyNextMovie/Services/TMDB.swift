import Foundation
import SwiftData

private let tmdbHost = "api.themoviedb.org"
private let popularPath = "/3/movie/popular"
private let searchPath = "/3/search/movie"
private let discoverPath = "/3/discover/movie"
private let detailsPath = "/3/movie/"
private let keyParameter = "api_key"
private let queryParameter = "query"
private let genreParameter = "with_genres"
private let httpStatusOK = 200
private let httpStatusUnauthorized = 401

nonisolated struct TMDBMoviePage: Decodable {
    let results: [Movie]
}

nonisolated struct TMDBError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

func tmdbURL(path: String, parameters: [URLQueryItem], apiKey: String) -> URL? {
    var components = URLComponents()
    components.scheme = "https"
    components.host = tmdbHost
    components.path = path
    components.queryItems = [URLQueryItem(name: keyParameter, value: apiKey)] + parameters
    return components.url
}

func tmdbPopularURL(apiKey: String) -> URL? {
    tmdbURL(path: popularPath, parameters: [], apiKey: apiKey)
}

func tmdbSearchURL(query: String, genreId: Int, apiKey: String) -> URL? {
    let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
    if !text.isEmpty {
        return tmdbURL(path: searchPath, parameters: [.init(name: queryParameter, value: text)], apiKey: apiKey)
    }
    let genres = genreId == noGenreId ? [] : [URLQueryItem(name: genreParameter, value: String(genreId))]
    return tmdbURL(path: discoverPath, parameters: genres, apiKey: apiKey)
}

func tmdbMovieDetailsURL(movieId: Int, apiKey: String) -> URL? {
    tmdbURL(
        path: detailsPath + String(movieId),
        parameters: [.init(name: "append_to_response", value: "credits,videos,release_dates,watch/providers,recommendations")],
        apiKey: apiKey
    )
}

func decodeTMDBMovies(_ data: Data) throws -> [Movie] {
    try tmdbDecoder().decode(TMDBMoviePage.self, from: data).results
}

func decodeTMDBMovieDetails(_ data: Data) throws -> MovieDetails {
    try tmdbDecoder().decode(MovieDetails.self, from: data)
}

private func tmdbDecoder() -> JSONDecoder {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return decoder
}

func checkTMDBResponse(_ response: URLResponse) throws {
    guard let response = response as? HTTPURLResponse else {
        throw TMDBError(message: "Invalid response from TMDB.")
    }
    if response.statusCode == httpStatusUnauthorized {
        throw TMDBError(message: "TMDB rejected the API key.")
    }
    guard response.statusCode == httpStatusOK else {
        throw TMDBError(message: "TMDB returned HTTP \(response.statusCode).")
    }
}

private func fetchTMDBData(_ address: URL?) async throws -> Data {
    guard !tmdbAPIKey().isEmpty else {
        throw TMDBError(message: "Missing TMDB API key. Add it to Config/Secrets.xcconfig.")
    }
    guard let address else { throw TMDBError(message: "Invalid TMDB URL.") }
    let (data, response) = try await URLSession.shared.data(from: address)
    try checkTMDBResponse(response)
    return data
}

func fetchPopularMovies() async throws -> [Movie] {
    try await decodeTMDBMovies(fetchTMDBData(tmdbPopularURL(apiKey: tmdbAPIKey())))
}

func searchTMDBMovies(query: String, genreId: Int) async throws -> [Movie] {
    let data = try await fetchTMDBData(tmdbSearchURL(query: query, genreId: genreId, apiKey: tmdbAPIKey()))
    return try filterMovies(decodeTMDBMovies(data), query: "", genreId: genreId)
}

func fetchMovieDetails(movieId: Int) async throws -> MovieDetails {
    try await decodeTMDBMovieDetails(fetchTMDBData(tmdbMovieDetailsURL(movieId: movieId, apiKey: tmdbAPIKey())))
}

func loadPopularMovies(cache: ModelContext) async throws -> [Movie] {
    let data = try await fetchWithCacheFallback(cache, key: "popular") {
        let response = try await fetchTMDBData(tmdbPopularURL(apiKey: tmdbAPIKey()))
        _ = try decodeTMDBMovies(response)
        return response
    }
    return try decodeTMDBMovies(data)
}

func loadMovieDetails(movieId: Int, cache: ModelContext) async throws -> MovieDetails {
    let data = try await fetchWithCacheFallback(cache, key: "details-\(movieId)") {
        let response = try await fetchTMDBData(tmdbMovieDetailsURL(movieId: movieId, apiKey: tmdbAPIKey()))
        _ = try decodeTMDBMovieDetails(response)
        return response
    }
    return try decodeTMDBMovieDetails(data)
}

let tmdbPathDiscoverMovies = "/3/discover/movie"
let tmdbPathSearchPeople = "/3/search/person"
let tmdbPathSearchKeywords = "/3/search/keyword"
nonisolated let noTMDBId = 0

nonisolated struct TMDBRequest: Equatable, Sendable {
    let path: String
    let parameters: [URLQueryItem]
}

typealias TMDBFetch = @MainActor @Sendable (_ request: TMDBRequest) async throws -> Data

private nonisolated struct TMDBIdPage: Decodable {
    nonisolated struct Entry: Decodable {
        let id: Int
    }
    let results: [Entry]
}

func fetchTMDBRequest(_ request: TMDBRequest) async throws -> Data {
    try await fetchTMDBData(tmdbURL(path: request.path, parameters: request.parameters, apiKey: tmdbAPIKey()))
}

func searchTMDBMoviesByFilters(_ filters: MovieFilters) async throws -> [Movie] {
    try await searchMoviesByFilters(filters, fetch: fetchTMDBRequest)
}

func searchMoviesByFilters(_ filters: MovieFilters, fetch: @escaping TMDBFetch) async throws -> [Movie] {
    if !filters.title.isEmpty {
        let data = try await fetch(tmdbNameSearchRequest(path: searchPath, name: filters.title))
        return try moviesMatchingFilters(decodeTMDBMovies(data), filters)
    }
    async let people = resolveNames(filters.people, path: tmdbPathSearchPeople, fetch: fetch)
    async let keywords = resolveNames(filters.keywords, path: tmdbPathSearchKeywords, fetch: fetch)
    let (personIds, keywordIds) = try await (people, keywords)
    guard !personIds.contains(noTMDBId) else { return [] }
    let request = tmdbDiscoverRequest(filters, personIds: personIds, keywordIds: keywordIds.filter { $0 != noTMDBId })
    guard !request.parameters.isEmpty else { return [] }
    let data = try await fetch(request)
    return try decodeTMDBMovies(data)
}

private func resolveNames(_ names: [String], path: String, fetch: @escaping TMDBFetch) async throws -> [Int] {
    try await withThrowingTaskGroup(of: (Int, Int).self) { group in
        for (offset, name) in names.enumerated() {
            let request = tmdbNameSearchRequest(path: path, name: name)
            group.addTask { @Sendable in
                let data = try await fetch(request)
                return (offset, try decodeFirstTMDBId(data))
            }
        }
        var ids = Array(repeating: noTMDBId, count: names.count)
        for try await (offset, id) in group {
            ids[offset] = id
        }
        return ids
    }
}

func tmdbDiscoverRequest(_ filters: MovieFilters, personIds: [Int], keywordIds: [Int]) -> TMDBRequest {
    var parameters: [URLQueryItem] = []
    if !filters.genreIds.isEmpty {
        parameters.append(.init(name: genreParameter, value: filters.genreIds.map(String.init).joined(separator: "|")))
    }
    if filters.fromYear != noYear {
        parameters.append(.init(name: "primary_release_date.gte", value: "\(filters.fromYear)-01-01"))
    }
    if filters.toYear != noYear {
        parameters.append(.init(name: "primary_release_date.lte", value: "\(filters.toYear)-12-31"))
    }
    if !personIds.isEmpty {
        parameters.append(.init(name: "with_people", value: personIds.map(String.init).joined(separator: ",")))
    }
    if !keywordIds.isEmpty {
        parameters.append(.init(name: "with_keywords", value: keywordIds.map(String.init).joined(separator: "|")))
    }
    return TMDBRequest(path: tmdbPathDiscoverMovies, parameters: parameters)
}

func tmdbNameSearchRequest(path: String, name: String) -> TMDBRequest {
    TMDBRequest(path: path, parameters: [.init(name: queryParameter, value: name)])
}

nonisolated func decodeFirstTMDBId(_ data: Data) throws -> Int {
    try JSONDecoder().decode(TMDBIdPage.self, from: data).results.first?.id ?? noTMDBId
}
