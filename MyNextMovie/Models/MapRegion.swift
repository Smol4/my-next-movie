import CoreLocation
import MapKit

let wroclawMapRegion = MKCoordinateRegion(
    center: CLLocationCoordinate2D(latitude: 51.0956, longitude: 17.0230),
    latitudinalMeters: 15500, longitudinalMeters: 14000
)

func regionMoved(_ region: MKCoordinateRegion, to center: CLLocationCoordinate2D) -> MKCoordinateRegion {
    MKCoordinateRegion(center: center, span: region.span)
}

func isInRegion(_ coordinate: CLLocationCoordinate2D, _ region: MKCoordinateRegion) -> Bool {
    abs(coordinate.latitude - region.center.latitude) <= region.span.latitudeDelta / 2
        && abs(coordinate.longitude - region.center.longitude) <= region.span.longitudeDelta / 2
}
