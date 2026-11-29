import Foundation
import Testing

@testable import MyNextMovie

@MainActor
struct MovieFiltersTests {
    @Test func validatesGenresYearsAndNames() {
        let filters = MovieFilters(
            genreIds: [0, genreIdComedy, genreIdComedy, genreIdDrama, genreIdHorror, genreIdAction],
            fromYear: 1999, toYear: 1990, people: [" Keanu Reeves ", "keanu reeves", "", "Carrie-Anne Moss"],
            keywords: ["one", "two", "three", "four"], title: " Matrix "
        )
        let result = validatedFilters(filters, currentYear: 2026)
        #expect(result.genreIds == [genreIdComedy, genreIdDrama, genreIdHorror])
        #expect(result.fromYear == 1990)
        #expect(result.toYear == 1999)
        #expect(result.people == ["Keanu Reeves", "Carrie-Anne Moss"])
        #expect(result.keywords == ["one", "two", "three"])
        #expect(result.title == "Matrix")
        #expect(!hasAnyFilter(noMovieFilters))
    }

    @Test func yearsAndGenresFilterTitleResults() {
        let filters = MovieFilters(genreIds: [genreIdAction], fromYear: 1999, toYear: 1999,
                                  people: [], keywords: [], title: "Matrix")
        #expect(moviesMatchingFilters(testMovies, filters).map(\.id) == [603])
        #expect(yearRangeText(fromYear: 1990, toYear: 1999) == "1990–1999")
    }

    @Test func discoverParametersKeepOrAndSemantics() {
        let filters = MovieFilters(genreIds: [28, 35], fromYear: 1990, toYear: 1999,
                                  people: [], keywords: [], title: "")
        let request = tmdbDiscoverRequest(filters, personIds: [1, 2], keywordIds: [3, 4])
        let values = Dictionary(uniqueKeysWithValues: request.parameters.map { ($0.name, $0.value ?? "") })
        #expect(values["with_genres"] == "28|35")
        #expect(values["with_people"] == "1,2")
        #expect(values["with_keywords"] == "3|4")
        #expect(values["primary_release_date.gte"] == "1990-01-01")
        #expect(values["primary_release_date.lte"] == "1999-12-31")
    }
}
