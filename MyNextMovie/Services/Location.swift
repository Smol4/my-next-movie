import CoreLocation

func findUserLocation() async -> UserLocation {
    let fallback = fallbackUserLocation
    return await withTaskGroup(of: UserLocation.self) { group in
        group.addTask { await receiveLiveLocation() }
        group.addTask {
            try? await Task.sleep(for: .seconds(10))
            return fallback
        }
        let position = await group.next()
        group.cancelAll()
        return position ?? fallback
    }
}

private func receiveLiveLocation() async -> UserLocation {
    let session = CLServiceSession(authorization: .whenInUse)
    defer { session.invalidate() }
    do {
        for try await update in CLLocationUpdate.liveUpdates() {
            if update.authorizationDenied { break }
            if let location = update.location { return knownLocation(location) }
        }
    } catch {
        return fallbackUserLocation
    }
    return fallbackUserLocation
}

func lastKnownUserLocation() -> UserLocation {
    guard let location = CLLocationManager().location else { return fallbackUserLocation }
    return knownLocation(location)
}

private func knownLocation(_ location: CLLocation) -> UserLocation {
    UserLocation(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, isKnown: true)
}
