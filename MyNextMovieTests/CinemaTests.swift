import MapKit
import Testing

@testable import MyNextMovie

@MainActor
struct CinemaTests {
    @Test func sortsCinemasClosestFirst() {
        let cinemas = cinemasSortedByDistance(testCinemas, from: testUserLocation)
        #expect(cinemas.first?.id == testCinemaDCF.id)
        #expect(cinemas.allSatisfy { $0.distanceInMeters > 0 })
        #expect(positionOfCinema(cinemas, cinemaId: testCinemaDCF.id) == 0)
        #expect(!containsCinema(cinemas, cinemaId: "missing"))
    }

    @Test func formatsDistanceAndPhoneNumber() {
        #expect(formattedDistance(850) == "850 m")
        #expect(formattedDistance(2400) == "2.4 km")
        #expect(formattedDistance(unknownDistance).isEmpty)
        #expect(phoneURL(testCinemaNoweHoryzonty)?.absoluteString == "tel:+48717864566")
        #expect(!hasPhoneNumber(testCinemaDCF))
        #expect(!hasWebsite(testCinemaDCF))
    }

    @Test func everyCinemaIsOnTheStartMap() {
        #expect(Set(wroclawCinemas.map(\.id)).count == wroclawCinemas.count)
        for cinema in wroclawCinemas {
            #expect(isInRegion(cinemaCoordinate(cinema), wroclawMapRegion))
            #expect(!cinema.address.isEmpty)
            #expect(hasWebsite(cinema))
        }
    }

    @Test func mapItemUsesCinemaName() {
        let item = mapItemForCinema(testCinemaDCF)
        #expect(item.name == testCinemaDCF.name)
        #expect(transportTypeForMapKit(.walking) == .walking)
        #expect(transportTypeForMapKit(.driving) == .automobile)
    }
}

@MainActor
struct CinemaMapViewModelTests {
    @Test func lastKnownLocationIsUsedWhenLiveLocationIsUnavailable() async {
        var calls = 0
        let model = CinemaMapViewModel(cinemas: testCinemas, findUserLocation: {
            calls += 1
            return fallbackUserLocation
        }, lastKnownLocation: { testUserLocation })
        #expect(model.cinemas.first?.name == "DCF")
        await model.locateUserIfNeeded()
        await model.locateUserIfNeeded()
        #expect(calls == 1)
        #expect(model.userLocation == testUserLocation)
        #expect(!model.isLocationUnavailable)
        model.toggleCinema(testCinemaDCF.id)
        #expect(model.selectedCinemaId == testCinemaDCF.id)
        model.toggleCinema(testCinemaDCF.id)
        #expect(model.selectedCinemaId == noCinemaSelected)
    }

    @Test func unavailableLocationKeepsCinemasVisible() async {
        let model = CinemaMapViewModel(cinemas: testCinemas, findUserLocation: { fallbackUserLocation })
        await model.locateUser()
        #expect(model.isLocationUnavailable)
        #expect(model.cinemas.count == testCinemas.count)
    }

    @Test func findsRouteForSelectedTravelMode() async {
        var mode: TravelMode?
        let model = CinemaDetailViewModel(cinema: testCinemaDCF, userLocation: testUserLocation) { _, _, travel in
            mode = travel
            return CinemaRoute(line: MKPolyline(), distanceInMeters: 950, expectedTravelTime: 720)
        }
        model.travelMode = .driving
        await model.loadRoute()
        #expect(mode == .driving)
        #expect(model.routeState == .loaded)
        #expect(routeSummary(model.route) == "12 min · 950 m")
    }
}
