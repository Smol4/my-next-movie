import CoreLocation
import Foundation

nonisolated let unknownDistance: CLLocationDistance = -1

nonisolated struct Cinema: Identifiable, Hashable {
    let id: String
    let name: String
    let address: String
    let phoneNumber: String
    let website: String
    let latitude: CLLocationDegrees
    let longitude: CLLocationDegrees
    var distanceInMeters = unknownDistance
}

nonisolated struct UserLocation: Equatable, Sendable {
    let latitude: CLLocationDegrees
    let longitude: CLLocationDegrees
    let isKnown: Bool
}

let noCinemaSelected = ""
let cinemaNotFound = -1
let fallbackCoordinate = CLLocationCoordinate2D(latitude: 51.1100, longitude: 17.0320)
let fallbackUserLocation = UserLocation(
    latitude: fallbackCoordinate.latitude, longitude: fallbackCoordinate.longitude, isKnown: false
)

func cinemaCoordinate(_ cinema: Cinema) -> CLLocationCoordinate2D {
    CLLocationCoordinate2D(latitude: cinema.latitude, longitude: cinema.longitude)
}

func userCoordinate(_ location: UserLocation) -> CLLocationCoordinate2D {
    CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude)
}

func distanceInMeters(from source: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) -> CLLocationDistance {
    CLLocation(latitude: source.latitude, longitude: source.longitude)
        .distance(from: CLLocation(latitude: destination.latitude, longitude: destination.longitude))
}

func cinemasSortedByDistance(_ cinemas: [Cinema], from location: UserLocation) -> [Cinema] {
    cinemas.map { cinema in
        var result = cinema
        result.distanceInMeters = location.isKnown
            ? distanceInMeters(from: userCoordinate(location), to: cinemaCoordinate(cinema)) : unknownDistance
        return result
    }.sorted(by: isCloser)
}

func isCloser(_ first: Cinema, _ second: Cinema) -> Bool {
    if first.distanceInMeters == second.distanceInMeters {
        return first.name.localizedStandardCompare(second.name) == .orderedAscending
    }
    return first.distanceInMeters < second.distanceInMeters
}

func positionOfCinema(_ cinemas: [Cinema], cinemaId: String) -> Int {
    cinemas.firstIndex { $0.id == cinemaId } ?? cinemaNotFound
}

func containsCinema(_ cinemas: [Cinema], cinemaId: String) -> Bool {
    positionOfCinema(cinemas, cinemaId: cinemaId) != cinemaNotFound
}

func formattedDistance(_ meters: CLLocationDistance) -> String {
    guard meters.isFinite, meters >= 0 else { return "" }
    if meters < 1000 { return "\(Int(meters.rounded())) m" }
    return String(format: "%.1f km", meters / 1000)
}

func phoneURL(_ cinema: Cinema) -> URL? {
    let digits = cinema.phoneNumber.filter { "0123456789".contains($0) }
    guard !digits.isEmpty else { return nil }
    let prefix = cinema.phoneNumber.trimmingCharacters(in: .whitespaces).hasPrefix("+") ? "+" : ""
    return URL(string: "tel:\(prefix)\(digits)")
}

func hasPhoneNumber(_ cinema: Cinema) -> Bool { phoneURL(cinema) != nil }

func websiteURL(_ cinema: Cinema) -> URL? {
    guard let address = URL(string: cinema.website), address.host != nil,
          ["https", "http"].contains(address.scheme ?? "") else { return nil }
    return address
}

func hasWebsite(_ cinema: Cinema) -> Bool { websiteURL(cinema) != nil }
