import Foundation
import Testing

@testable import MyNextMovie

@MainActor
struct FilteredSearchTests {
    @Test func resolvesNamesBeforeDiscoveringFilms() async throws {
        let stub = StubTMDB()
        let filters = MovieFilters(genreIds: [28], fromYear: 1990, toYear: 1999,
                                  people: ["Keanu Reeves"], keywords: ["simulation"], title: "")
        _ = try await searchMoviesByFilters(filters, fetch: stub.fetch)
        let discover = try #require(stub.requests.last)
        #expect(stub.requests.count == 3)
        #expect(discover.path == tmdbPathDiscoverMovies)
        #expect(discover.parameters.contains(URLQueryItem(name: "with_people", value: "7")))
        #expect(discover.parameters.contains(URLQueryItem(name: "with_keywords", value: "9")))
    }

    @Test func unknownPersonDoesNotReturnPopularMovies() async throws {
        let stub = StubTMDB()
        let filters = MovieFilters(genreIds: [28], fromYear: 0, toYear: 0,
                                  people: ["unknown"], keywords: [], title: "")
        let results = try await searchMoviesByFilters(filters, fetch: stub.fetch)
        #expect(results.isEmpty)
        #expect(stub.requests.map(\.path) == [tmdbPathSearchPeople])
    }
}

@MainActor
private final class StubTMDB {
    var requests: [TMDBRequest] = []

    func fetch(_ request: TMDBRequest) async throws -> Data {
        requests.append(request)
        if request.parameters.first?.value == "unknown" {
            return Data(#"{"results":[]}"#.utf8)
        }
        if request.path == tmdbPathSearchPeople {
            return Data(#"{"results":[{"id":7}]}"#.utf8)
        }
        if request.path == tmdbPathSearchKeywords {
            return Data(#"{"results":[{"id":9}]}"#.utf8)
        }
        return Data(#"{"results":[]}"#.utf8)
    }
}
