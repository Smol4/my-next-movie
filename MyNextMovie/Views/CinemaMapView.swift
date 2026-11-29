import CoreLocation
import MapKit
import SwiftUI

enum CinemaMapPlacement {
    case tab
    case sheet
}

struct CinemaMapView: View {
    @State private var viewModel: CinemaMapViewModel
    @State private var cameraPosition = MapCameraPosition.region(wroclawMapRegion)
    @State private var selectedCinemaId: String?
    @Environment(\.dismiss) private var dismiss
    private let findRoute: CinemaRouteFinder
    private let placement: CinemaMapPlacement

    init(viewModel: CinemaMapViewModel, findRoute: @escaping CinemaRouteFinder = findMapKitRoute,
         placement: CinemaMapPlacement = .tab) {
        _viewModel = State(initialValue: viewModel)
        self.findRoute = findRoute
        self.placement = placement
    }

    var body: some View {
        VStack(spacing: 0) {
            Map(position: $cameraPosition, selection: $selectedCinemaId) {
                UserAnnotation()
                ForEach(viewModel.cinemas) { cinema in
                    Marker(cinema.name, systemImage: "film", coordinate: cinemaCoordinate(cinema))
                        .tag(cinema.id)
                }
            }
            .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
            .mapControls {
                MapUserLocationButton()
                MapCompass()
            }
            .containerRelativeFrame(.vertical) { height, _ in height * 0.45 }
            if viewModel.isLocationUnavailable {
                Text("Turn on location to see distances and routes.")
                    .font(.caption).foregroundStyle(.secondary).padding(spacingSmall)
            }
            cinemaList
        }
        .navigationTitle("Cinemas in Wrocław")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if placement == .sheet {
                Button("Done") { dismiss() }
            }
        }
        .navigationDestination(for: Cinema.self) { cinema in
            CinemaDetailView(viewModel: CinemaDetailViewModel(
                cinema: cinema, userLocation: viewModel.userLocation, findRoute: findRoute
            ))
        }
        .task {
            await viewModel.locateUserIfNeeded()
            if selectedCinemaId == nil {
                cameraPosition = .region(viewModel.visibleRegion)
            }
        }
    }

    private var cinemaList: some View {
        ScrollViewReader { reader in
            List(viewModel.cinemas) { cinema in
                HStack {
                    Button {
                        selectedCinemaId = selectedCinemaId == cinema.id ? nil : cinema.id
                        if selectedCinemaId != nil {
                            cameraPosition = .region(regionMoved(viewModel.visibleRegion, to: cinemaCoordinate(cinema)))
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: spacingTiny) {
                            Text(cinema.name).font(.headline)
                            Text(cinema.address).font(.subheadline).foregroundStyle(.secondary)
                            if cinema.distanceInMeters >= 0 {
                                Text(formattedDistance(cinema.distanceInMeters)).font(.caption)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    NavigationLink(value: cinema) {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel("Cinema details")
                }
                .listRowBackground(selectedCinemaId == cinema.id ? Color.accentColor.opacity(0.12) : Color.clear)
                .id(cinema.id)
            }
            .listStyle(.plain)
            .onChange(of: selectedCinemaId) { _, id in
                if let id {
                    withAnimation { reader.scrollTo(id, anchor: .center) }
                }
            }
        }
    }
}
