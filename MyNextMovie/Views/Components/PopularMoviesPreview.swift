import SwiftUI

struct PopularMoviesPreview<Content: View>: View {
    @State private var model = MovieListViewModel(loadMovies: fetchPopularMovies)
    @ViewBuilder let content: ([Movie]) -> Content

    var body: some View {
        Group {
            switch model.state {
            case .idle, .loading:
                ProgressView()
            case .loaded:
                content(model.movies)
            case .failed:
                Text(model.errorMessage)
            }
        }
        .task { await model.loadIfNeeded() }
    }
}
