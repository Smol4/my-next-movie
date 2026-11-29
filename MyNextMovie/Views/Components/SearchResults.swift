import SwiftUI

struct SearchResults: View {
    let movies: [Movie]
    let query: String

    var body: some View {
        if movies.isEmpty {
            ContentUnavailableView.search(text: query)
        } else {
            List(movies) { SearchResultRow(movie: $0) }
                .listStyle(.plain)
        }
    }
}

struct SearchResultRow: View {
    let movie: Movie

    var body: some View {
        NavigationLink(value: movie) {
            HStack(spacing: spacingMedium) {
                PosterView(movie: movie, cornerRadius: thumbnailCornerRadius).frame(width: 56)
                VStack(alignment: .leading, spacing: spacingExtraSmall) {
                    Text(movie.title).font(.headline).lineLimit(2)
                    Text(movieSubtitle(movie)).font(.subheadline).foregroundStyle(.secondary)
                    Text(ratingWithStar(movie)).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, spacingExtraSmall)
        }
    }
}
