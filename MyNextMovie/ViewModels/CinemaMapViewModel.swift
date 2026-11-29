import MapKit
import Observation

@Observable
final class CinemaMapViewModel {
    private(set) var cinemas: [Cinema]
    private(set) var userLocation = fallbackUserLocation
    private(set) var selectedCinemaId = noCinemaSelected
    private(set) var didAskForLocation = false
    var visibleRegion = wroclawMapRegion

    private let locate: UserLocationFinder
    private let lastKnown: LastKnownLocationReader

    init(cinemas: [Cinema], findUserLocation: @escaping UserLocationFinder,
         lastKnownLocation: @escaping LastKnownLocationReader = { fallbackUserLocation }) {
        self.cinemas = cinemas.sorted(by: isCloser)
        locate = findUserLocation
        lastKnown = lastKnownLocation
    }

    var isLocationUnavailable: Bool { didAskForLocation && !userLocation.isKnown }

    func locateUserIfNeeded() async {
        guard !didAskForLocation else { return }
        await locateUser()
    }

    func locateUser() async {
        didAskForLocation = true
        updateLocation(lastKnown())
        updateLocation(await locate())
    }

    private func updateLocation(_ location: UserLocation) {
        guard location.isKnown else { return }
        userLocation = location
        cinemas = cinemasSortedByDistance(cinemas, from: location)
        visibleRegion = regionMoved(wroclawMapRegion, to: userCoordinate(location))
    }

    func toggleCinema(_ cinemaId: String) {
        selectedCinemaId = selectedCinemaId == cinemaId ? noCinemaSelected : cinemaId
    }
}

func makeCinemaMapViewModel() -> CinemaMapViewModel {
    CinemaMapViewModel(
        cinemas: wroclawCinemas, findUserLocation: findUserLocation, lastKnownLocation: lastKnownUserLocation
    )
}
