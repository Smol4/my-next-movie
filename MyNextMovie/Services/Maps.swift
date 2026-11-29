import CoreLocation
import Foundation
import MapKit

typealias UserLocationFinder = () async -> UserLocation
typealias LastKnownLocationReader = () -> UserLocation
typealias CinemaRouteFinder = (UserLocation, Cinema, TravelMode) async throws -> CinemaRoute

enum TravelMode: Hashable {
    case walking
    case driving
}

struct CinemaRoute {
    let line: MKPolyline
    let distanceInMeters: CLLocationDistance
    let expectedTravelTime: TimeInterval
}

let noRoute = CinemaRoute(line: MKPolyline(), distanceInMeters: unknownDistance, expectedTravelTime: 0)

struct NoRouteFound: LocalizedError {
    var errorDescription: String? { "Maps found no way to this cinema." }
}

func mapItemForCinema(_ cinema: Cinema) -> MKMapItem {
    let location = CLLocation(latitude: cinema.latitude, longitude: cinema.longitude)
    let item = MKMapItem(location: location, address: nil)
    item.name = cinema.name
    return item
}

func transportTypeForMapKit(_ mode: TravelMode) -> MKDirectionsTransportType {
    mode == .walking ? .walking : .automobile
}

func findMapKitRoute(userLocation: UserLocation, cinema: Cinema, travelMode: TravelMode) async throws -> CinemaRoute {
    let request = MKDirections.Request()
    request.source = MKMapItem(
        location: CLLocation(latitude: userLocation.latitude, longitude: userLocation.longitude), address: nil
    )
    request.destination = mapItemForCinema(cinema)
    request.transportType = transportTypeForMapKit(travelMode)
    let directions = MKDirections(request: request)
    let response = try await directions.calculate()
    guard let route = response.routes.first else { throw NoRouteFound() }
    return CinemaRoute(line: route.polyline, distanceInMeters: route.distance, expectedTravelTime: route.expectedTravelTime)
}

func openCinemaInMaps(_ cinema: Cinema, travelMode: TravelMode) {
    let mode = travelMode == .walking ? MKLaunchOptionsDirectionsModeWalking : MKLaunchOptionsDirectionsModeDriving
    _ = mapItemForCinema(cinema).openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: mode])
}

func findLookAroundScene(_ cinema: Cinema) async -> MKLookAroundScene? {
    try? await MKLookAroundSceneRequest(coordinate: cinemaCoordinate(cinema)).scene
}
