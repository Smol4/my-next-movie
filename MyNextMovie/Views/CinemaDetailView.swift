import CoreLocation
import MapKit
import SwiftUI

struct CinemaDetailView: View {
    @State private var viewModel: CinemaDetailViewModel
    @State private var scene: MKLookAroundScene?
    @State private var cameraPosition = MapCameraPosition.automatic

    init(viewModel: CinemaDetailViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        List {
            Section {
                Map(position: $cameraPosition) {
                    Marker(viewModel.cinema.name, coordinate: cinemaCoordinate(viewModel.cinema))
                    if viewModel.routeState == .loaded {
                        MapPolyline(viewModel.route.line).stroke(.blue, lineWidth: 5)
                    }
                }
                .frame(height: 220)
                Text(viewModel.cinema.address)
                if viewModel.cinema.distanceInMeters >= 0 {
                    Text(formattedDistance(viewModel.cinema.distanceInMeters)).foregroundStyle(.secondary)
                }
            }
            Section("Way There") {
                Picker("Travel mode", selection: $viewModel.travelMode) {
                    Text("Walk").tag(TravelMode.walking)
                    Text("Drive").tag(TravelMode.driving)
                }
                .pickerStyle(.segmented)
                if !viewModel.canFindRoute {
                    Text("Location is needed to preview a route.").foregroundStyle(.secondary)
                }
                switch viewModel.routeState {
                case .idle: EmptyView()
                case .loading: ProgressView()
                case .loaded: Text(routeSummary(viewModel.route))
                case .failed: Text(viewModel.errorMessage).foregroundStyle(.secondary)
                }
                Button("Directions in Maps", systemImage: "arrow.triangle.turn.up.right.diamond") {
                    openCinemaInMaps(viewModel.cinema, travelMode: viewModel.travelMode)
                }
                if let address = phoneURL(viewModel.cinema) {
                    Link(viewModel.cinema.phoneNumber, destination: address)
                }
                if let address = websiteURL(viewModel.cinema) {
                    Link("Website", destination: address)
                }
            }
            if let scene {
                Section("Look Around") {
                    LookAroundPreview(initialScene: scene).frame(height: 200)
                }
            }
        }
        .navigationTitle(viewModel.cinema.name)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: viewModel.travelMode) {
            await viewModel.loadRoute()
            if viewModel.routeState == .loaded {
                cameraPosition = .rect(viewModel.route.line.boundingMapRect)
            }
        }
        .task { scene = await findLookAroundScene(viewModel.cinema) }
    }
}
