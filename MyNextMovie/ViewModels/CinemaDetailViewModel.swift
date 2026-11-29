import Foundation
import Observation

@Observable
final class CinemaDetailViewModel {
    let cinema: Cinema
    let userLocation: UserLocation
    var travelMode = TravelMode.walking
    private(set) var route = noRoute
    private(set) var routeState = LoadState.idle
    private(set) var errorMessage = ""

    private let findRoute: CinemaRouteFinder

    init(cinema: Cinema, userLocation: UserLocation, findRoute: @escaping CinemaRouteFinder) {
        self.cinema = cinema
        self.userLocation = userLocation
        self.findRoute = findRoute
    }

    var canFindRoute: Bool { userLocation.isKnown }

    func loadRoute() async {
        guard canFindRoute else { return }
        let mode = travelMode
        route = noRoute
        routeState = .loading
        do {
            let result = try await findRoute(userLocation, cinema, mode)
            guard !Task.isCancelled, mode == travelMode else { return }
            route = result
            routeState = .loaded
        } catch {
            guard !Task.isCancelled, mode == travelMode else { return }
            errorMessage = error.localizedDescription
            routeState = .failed
        }
    }
}

func formattedTravelTime(_ seconds: TimeInterval) -> String {
    guard seconds.isFinite, seconds > 0 else { return "" }
    return "\(max(1, Int((seconds / 60).rounded()))) min"
}

func routeSummary(_ route: CinemaRoute) -> String {
    [formattedTravelTime(route.expectedTravelTime), formattedDistance(route.distanceInMeters)]
        .filter { !$0.isEmpty }.joined(separator: textSeparator)
}
