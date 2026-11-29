import Foundation
import Testing

@testable import MyNextMovie

@MainActor
struct TMDBTests {
    private let fixture = Data("""
        {"results":[{"id":603,"title":"The Matrix","overview":"Simulation",
        "release_date":"1999-03-31","poster_path":null,"vote_average":8.24,"genre_ids":[28,878]}]}
        """.utf8)

    @Test func decodesSnakeCaseKeys() throws {
        let movie = try #require(decodeTMDBMovies(fixture).first)
        #expect(movie.releaseDate == "1999-03-31")
        #expect(movie.voteAverage == 8.24)
        #expect(movie.genreIds == [28, 878])
    }

    @Test func decodesMissingPosterAsNil() throws {
        let movie = try #require(decodeTMDBMovies(fixture).first)
        #expect(movie.posterPath == nil)
    }

    @Test func decodingFailsForOtherJSON() {
        #expect(throws: DecodingError.self) {
            try decodeTMDBMovies(Data(#"{"status_code":7}"#.utf8))
        }
    }

    @Test func popularURLHasAPIKey() {
        #expect(tmdbPopularURL(apiKey: "test-key")?.absoluteString ==
                "https://api.themoviedb.org/3/movie/popular?api_key=test-key")
    }

    @Test func searchWithTextUsesSearchEndpoint() throws {
        let url = try #require(tmdbSearchURL(query: "  pan tadeusz  ", genreId: genreIdDrama, apiKey: "test"))
        #expect(url.path == "/3/search/movie")
        #expect(url.absoluteString.contains("query=pan%20tadeusz"))
    }

    @Test func searchWithGenreOnlyUsesDiscoverEndpoint() throws {
        let url = try #require(tmdbSearchURL(query: "", genreId: genreIdDrama, apiKey: "test"))
        #expect(url.path == "/3/discover/movie")
        #expect(url.absoluteString.contains("with_genres=18"))
    }

    @Test func detailsURLAppendsEveryPart() throws {
        let url = try #require(tmdbMovieDetailsURL(movieId: 603, apiKey: "test"))
        #expect(url.path == "/3/movie/603")
        let parameters = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        let parts = parameters?.first { $0.name == "append_to_response" }?.value
        #expect(parts == "credits,videos,release_dates,watch/providers,recommendations")
    }

    @Test func okResponsePasses() throws {
        try checkTMDBResponse(response(200))
    }

    @Test func rejectedResponseShowsReason() throws {
        let unauthorized = try response(401)
        let missing = try response(404)
        #expect(throws: TMDBError.self) { try checkTMDBResponse(unauthorized) }
        do {
            try checkTMDBResponse(unauthorized)
        } catch {
            #expect(error.localizedDescription.contains("API key"))
        }
        do {
            try checkTMDBResponse(missing)
        } catch {
            #expect(error.localizedDescription.contains("404"))
        }
    }

    private func response(_ status: Int) throws -> HTTPURLResponse {
        let url = try #require(tmdbPopularURL(apiKey: "test"))
        return try #require(HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil))
    }
}
