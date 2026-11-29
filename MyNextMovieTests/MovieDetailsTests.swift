import Foundation
import Testing

@testable import MyNextMovie

@MainActor
struct MovieDetailsTests {
    private let fixture = Data("""
        {"id":603,"tagline":"Free your mind","runtime":136,
         "credits":{"cast":[{"id":1,"name":"Keanu Reeves","character":"Neo","profile_path":"/neo.jpg"},
                            {"id":2,"name":"Carrie-Anne Moss","character":"Trinity","profile_path":null}],
                    "crew":[{"id":3,"name":"Lana Wachowski","job":"Director"},
                            {"id":3,"name":"Lana Wachowski","job":"Director"},
                            {"id":4,"name":"Lilly Wachowski","job":"Director"}]},
         "videos":{"results":[{"key":"other","site":"Vimeo","type":"Trailer","official":true},
                              {"key":"unofficial","site":"YouTube","type":"Trailer","official":false},
                              {"key":"official","site":"YouTube","type":"Trailer","official":true}]},
         "release_dates":{"results":[{"iso_3166_1":"PL","release_dates":[
            {"certification":"","release_date":"2026-10-17T00:00:00.000Z","type":2},
            {"certification":"16","release_date":"2026-10-17T00:00:00.000Z","type":3}]}]},
         "watch/providers":{"results":{"PL":{"link":"https://example.com",
           "flatrate":[{"provider_id":8,"provider_name":"Netflix","logo_path":null}]}}},
         "recommendations":{"results":[{"id":604,"title":"The Matrix Reloaded","overview":"",
         "release_date":"2003-05-15","poster_path":null,"vote_average":7.1,"genre_ids":[28]}]}}
        """.utf8)

    @Test func decodesAppendedSections() throws {
        let details = try decodeTMDBMovieDetails(fixture)
        #expect(details.id == 603)
        #expect(details.tagline == "Free your mind")
        #expect(details.credits.cast.first?.profilePath == "/neo.jpg")
        #expect(details.credits.cast.last?.profilePath == nil)
        #expect(details.releaseDates.results.first?.countryCode == "PL")
        #expect(details.recommendations.results.first?.id == 604)
        #expect(hasWatchProviders(watchProviders(details, regionCode: "PL")))
        #expect(!hasWatchProviders(watchProviders(details, regionCode: "US")))
    }

    @Test func factsAndTrailerUsePreferredValues() throws {
        let details = try decodeTMDBMovieDetails(fixture)
        #expect(formattedRuntime(details) == "2h 16m")
        #expect(formattedRuntime(emptyMovieDetails).isEmpty)
        #expect(directorNames(details) == "Lana Wachowski, Lilly Wachowski")
        #expect(ageCertification(details, regionCode: "PL") == "16")
        #expect(ageCertification(details, regionCode: "US").isEmpty)
        #expect(trailerKey(details) == "official")
        #expect(trailerURL(details)?.absoluteString == "https://www.youtube.com/watch?v=official")
        #expect(!hasTrailer(emptyMovieDetails))
        let movie = makeMovie(releaseDate: "1999-03-31", voteAverage: 8.2)
        #expect(movieFactsLine(movie, details, regionCode: "PL") == "1999 · ★ 8.2 · 2h 16m · 16")
    }

    @Test func cinemaPremiereUsesCountryAndDate() throws {
        let details = try decodeTMDBMovieDetails(fixture)
        let today = Date(timeIntervalSince1970: 1_793_923_200)
        #expect(isInCinemas(details, regionCode: "PL", today: today))
        #expect(!isInCinemas(details, regionCode: "US", today: today))
        #expect(!isInCinemas(details, regionCode: "PL", today: today.addingTimeInterval(60 * 86_400)))
        #expect(!isInCinemas(details, regionCode: "PL", today: today.addingTimeInterval(-60 * 86_400)))
        #expect(daysSinceReleaseDay("invalid", today: today) == -1)
    }
}

@MainActor
struct MovieDetailViewModelTests {
    @Test func loadsDetailsOfItsMovieOnlyOnce() async {
        var ids: [Int] = []
        let model = MovieDetailViewModel(movieId: 603) {
            ids.append($0)
            return emptyMovieDetails
        }
        #expect(model.state == .idle)
        #expect(model.details.credits.cast.isEmpty)
        await model.loadIfNeeded()
        await model.loadIfNeeded()
        #expect(ids == [603])
        #expect(model.state == .loaded)
    }

    @Test func showsErrorWhenLoadingFails() async {
        let model = MovieDetailViewModel(movieId: 603) { _ in throw NoConnection() }
        await model.load()
        #expect(model.state == .failed)
        #expect(model.errorMessage == "No connection")
    }
}
