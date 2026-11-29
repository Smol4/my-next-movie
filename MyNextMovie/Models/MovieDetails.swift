import Foundation

nonisolated struct MovieDetails: Decodable {
    let id: Int
    let tagline: String
    let runtime: Int?
    let credits: Credits
    let videos: VideoList
    let releaseDates: ReleaseDateList
    let watchProviders: WatchProviderList
    let recommendations: TMDBMoviePage

    enum CodingKeys: String, CodingKey {
        case id, tagline, runtime, credits, videos, releaseDates, recommendations
        case watchProviders = "watch/providers"
    }
}

nonisolated struct Credits: Decodable {
    let cast: [CastMember]
    let crew: [CrewMember]
}

nonisolated struct CastMember: Decodable, Identifiable {
    let id: Int
    let name: String
    let character: String
    let profilePath: String?
}

nonisolated struct CrewMember: Decodable {
    let id: Int
    let name: String
    let job: String
}

nonisolated struct VideoList: Decodable {
    let results: [Video]
}

nonisolated struct Video: Decodable {
    let key: String
    let site: String
    let type: String
    let official: Bool
}

nonisolated struct ReleaseDateList: Decodable {
    let results: [CountryReleaseDates]
}

nonisolated struct CountryReleaseDates: Decodable {
    let countryCode: String
    let releaseDates: [ReleaseDate]

    enum CodingKeys: String, CodingKey {
        case countryCode = "iso31661"
        case releaseDates
    }
}

nonisolated struct ReleaseDate: Decodable {
    let certification: String
    var type: Int? = nil
    var releaseDate: String? = nil
}

nonisolated struct WatchProviderList: Decodable {
    let results: [String: CountryWatchProviders]
}

nonisolated struct CountryWatchProviders: Decodable {
    let link: String
    let flatrate: [WatchProvider]?
    let rent: [WatchProvider]?
    let buy: [WatchProvider]?
}

nonisolated struct WatchProvider: Decodable, Identifiable {
    let providerId: Int
    let providerName: String
    let logoPath: String?
    var id: Int { providerId }
}

let noWatchProviders = CountryWatchProviders(link: "", flatrate: nil, rent: nil, buy: nil)
let watchRegionCode = Locale.current.region?.identifier ?? "PL"
let emptyMovieDetails = MovieDetails(
    id: 0, tagline: "", runtime: nil,
    credits: Credits(cast: [], crew: []), videos: VideoList(results: []),
    releaseDates: ReleaseDateList(results: []), watchProviders: WatchProviderList(results: [:]),
    recommendations: TMDBMoviePage(results: [])
)

func formattedRuntime(_ details: MovieDetails) -> String {
    guard let minutes = details.runtime, minutes > 0 else { return "" }
    if minutes < 60 { return "\(minutes)m" }
    return "\(minutes / 60)h \(minutes % 60)m"
}

func directorNames(_ details: MovieDetails) -> String {
    var names = Set<String>()
    return details.credits.crew.compactMap { member in
        guard member.job == "Director", names.insert(member.name).inserted else { return nil }
        return member.name
    }.joined(separator: ", ")
}

func ageCertification(_ details: MovieDetails, regionCode: String) -> String {
    details.releaseDates.results.first { $0.countryCode == regionCode }?
        .releaseDates.first { !$0.certification.isEmpty }?.certification ?? ""
}

func trailerKey(_ details: MovieDetails) -> String {
    let trailers = details.videos.results.filter {
        $0.site == "YouTube" && $0.type == "Trailer" && !$0.key.isEmpty
    }
    return trailers.first { $0.official }?.key ?? trailers.first?.key ?? ""
}

func trailerURL(_ details: MovieDetails) -> URL? {
    let key = trailerKey(details)
    guard !key.isEmpty else { return nil }
    var address = URLComponents(string: "https://www.youtube.com/watch")
    address?.queryItems = [URLQueryItem(name: "v", value: key)]
    return address?.url
}

func hasTrailer(_ details: MovieDetails) -> Bool {
    trailerURL(details) != nil
}

func movieFactsLine(_ movie: Movie, _ details: MovieDetails, regionCode: String) -> String {
    [yearAndRating(movie), formattedRuntime(details), ageCertification(details, regionCode: regionCode)]
        .filter { !$0.isEmpty }
        .joined(separator: textSeparator)
}

func watchProviders(_ details: MovieDetails, regionCode: String) -> CountryWatchProviders {
    details.watchProviders.results[regionCode] ?? noWatchProviders
}

func hasWatchProviders(_ providers: CountryWatchProviders) -> Bool {
    [providers.flatrate, providers.rent, providers.buy].contains { !($0 ?? []).isEmpty }
}

func profileURL(_ castMember: CastMember) -> URL? {
    tmdbImageURL(castMember.profilePath, size: "w185")
}

func logoURL(_ provider: WatchProvider) -> URL? {
    tmdbImageURL(provider.logoPath, size: "w92")
}

private func tmdbImageURL(_ path: String?, size: String) -> URL? {
    guard let path, !path.isEmpty else { return nil }
    return URL(string: "https://image.tmdb.org/t/p/\(size)" + path)
}

let releaseTypeTheatricalLimited = 2
let releaseTypeTheatrical = 3
let typicalCinemaRunInDays = 42

func daysSinceReleaseDay(_ releaseDate: String, today: Date) -> Int {
    let yearMonthDay = String(releaseDate.prefix(10))
    guard yearMonthDay.count == 10,
          let release = try? Date.ISO8601FormatStyle().year().month().day().dateSeparator(.dash).parse(yearMonthDay) else { return -1 }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
    let days = calendar.dateComponents([.day], from: release, to: calendar.startOfDay(for: today)).day ?? -1
    return max(-1, days)
}

func isInCinemas(_ details: MovieDetails, regionCode: String, today: Date) -> Bool {
    let dates = details.releaseDates.results.filter { $0.countryCode == regionCode }.flatMap(\.releaseDates)
    return dates.contains { release in
        guard release.type == releaseTypeTheatricalLimited || release.type == releaseTypeTheatrical else { return false }
        let days = daysSinceReleaseDay(release.releaseDate ?? "", today: today)
        return (0...typicalCinemaRunInDays).contains(days)
    }
}
