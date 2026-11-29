import SwiftUI
import SwiftData

private let backdropHeight: CGFloat = 440
private let backdropBlurRadius: CGFloat = 40
private let posterWidthOnBackdrop: CGFloat = 200
private let posterShadowColor = Color.black.opacity(0.35)
private let posterShadowRadius: CGFloat = 20
private let posterShadowOffset: CGFloat = 10

struct MovieDetailView: View {
    let movie: Movie
    @State private var viewModel: MovieDetailViewModel
    @State private var showingCinemas = false

    init(movie: Movie, loadDetails: @escaping MovieDetailsLoader = { _ in emptyMovieDetails }) {
        self.movie = movie
        _viewModel = State(initialValue: MovieDetailViewModel(movieId: movie.id, loadDetails: loadDetails))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacingExtraLarge) {
                MovieBackdrop(movie: movie)
                VStack(alignment: .leading, spacing: spacingExtraLarge) {
                    MovieInfo(movie: movie, details: viewModel.details)
                    if isInCinemas(viewModel.details, regionCode: "PL", today: .now) {
                        Button("Now in Cinemas", systemImage: "map") { showingCinemas = true }
                            .buttonStyle(.bordered)
                        Text("Check each cinema’s website for showtimes.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    detailsContent
                }
                .padding(.horizontal)
            }
            .padding(.bottom, spacingHuge)
        }
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { SaveMovieButton(movie: movie) }
        .task { await viewModel.loadIfNeeded() }
        .sheet(isPresented: $showingCinemas) {
            NavigationStack {
                CinemaMapView(viewModel: makeCinemaMapViewModel(), placement: .sheet)
            }
        }
    }

    @ViewBuilder
    private var detailsContent: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView().frame(maxWidth: .infinity)
        case .loaded:
            MovieDetailSections(details: viewModel.details)
        case .failed:
            ErrorView(title: "Could not load details", message: viewModel.errorMessage) {
                Task { await viewModel.load() }
            }
        }
    }
}

private struct MovieBackdrop: View {
    let movie: Movie

    var body: some View {
        GeometryReader { geometry in
            BlurredPoster(movie: movie, backdropSize: geometry.size)
        }
        .frame(height: backdropHeight)
        .clipped()
        .overlay { fadeToBackground }
        .overlay(alignment: .bottom) { sharpPoster }
    }

    private var fadeToBackground: some View {
        LinearGradient(
            colors: [.clear, Color(.systemBackground)],
            startPoint: .center,
            endPoint: .bottom
        )
    }

    private var sharpPoster: some View {
        PosterView(movie: movie)
            .frame(width: posterWidthOnBackdrop)
            .shadow(color: posterShadowColor, radius: posterShadowRadius, y: posterShadowOffset)
    }
}

private struct BlurredPoster: View {
    let movie: Movie
    let backdropSize: CGSize

    var body: some View {
        PosterView(movie: movie, cornerRadius: 0)
            .frame(width: backdropSize.width)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: backdropSize.width, height: backdropSize.height)
            .blur(radius: backdropBlurRadius, opaque: true)
    }
}

private struct MovieInfo: View {
    let movie: Movie
    let details: MovieDetails

    var body: some View {
        VStack(alignment: .leading, spacing: spacingLarge) {
            VStack(alignment: .leading, spacing: spacingSmall) {
                Text(movie.title).font(.system(.largeTitle, design: .serif, weight: .bold))
                if !details.tagline.isEmpty {
                    Text(details.tagline).italic().foregroundStyle(.secondary)
                }
                Text(movieFactsLine(movie, details, regionCode: watchRegionCode))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            GenreRow(genreIds: knownGenreIds(movie))
            if !movie.overview.isEmpty {
                VStack(alignment: .leading, spacing: spacingSmall) {
                    Text("Overview").font(.headline)
                    Text(movie.overview).foregroundStyle(.secondary)
                }
            }
            let directors = directorNames(details)
            if !directors.isEmpty {
                LabeledContent("Directed by", value: directors)
            }
        }
    }
}

private struct GenreRow: View {
    let genreIds: [Int]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: spacingSmall) {
                ForEach(genreIds, id: \.self) { GenreChip(genreId: $0) }
            }
        }
        .scrollClipDisabled()
    }
}

#Preview {
    PopularMoviesPreview { movies in
        if let movie = movies.first {
            NavigationStack {
                MovieDetailView(movie: movie, loadDetails: fetchMovieDetails)
            }
            .modelContainer(for: storedModelTypes, inMemory: true)
        }
    }
}
