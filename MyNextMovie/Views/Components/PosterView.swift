import SwiftUI

private let posterAspectRatio: CGFloat = 2 / 3

private let placeholderTopGray = Color(white: 0.28)
private let placeholderBottomGray = Color(white: 0.06)

private let genreSymbolSizeToPosterWidth: CGFloat = 0.3
private let genreSymbolOpacity = 0.2

private let minimumPosterWidthForTitle: CGFloat = 100
private let posterTitleMaxLines = 3

struct PosterView: View {
    let movie: Movie
    var cornerRadius = posterCornerRadius

    @Environment(\.redactionReasons) private var redactionReasons

    var body: some View {
        Color.clear
            .aspectRatio(posterAspectRatio, contentMode: .fit)
            .overlay { posterImage }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    @ViewBuilder
    private var posterImage: some View {
        if !redactionReasons.isEmpty {
            Rectangle().fill(.quaternary)
        } else if hasPoster(movie) {
            AsyncImage(url: posterURL(movie)) { loadedImage in
                loadedImage.resizable().scaledToFill()
            } placeholder: {
                PosterPlaceholder(movie: movie)
            }
        } else {
            PosterPlaceholder(movie: movie)
        }
    }
}

private struct PosterPlaceholder: View {
    let movie: Movie

    var body: some View {
        GeometryReader { geometry in
            PosterArt(movie: movie, posterWidth: geometry.size.width)
        }
    }
}

private struct PosterArt: View {
    let movie: Movie
    let posterWidth: CGFloat

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: [placeholderTopGray, placeholderBottomGray],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            genreSymbol
            if posterWidth >= minimumPosterWidthForTitle {
                posterTitle
            }
        }
    }

    private var genreSymbol: some View {
        Image(systemName: genreSymbolName(mainGenreId(movie)))
            .font(.system(size: posterWidth * genreSymbolSizeToPosterWidth, weight: .light))
            .foregroundStyle(.white.opacity(genreSymbolOpacity))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var posterTitle: some View {
        Text(movie.title)
            .font(.system(.headline, design: .serif, weight: .bold))
            .foregroundStyle(.white)
            .lineLimit(posterTitleMaxLines)
            .padding(spacingMedium)
    }
}

#Preview {
    PopularMoviesPreview { movies in
        if let movie = movies.first {
            PosterView(movie: movie).frame(width: 180)
        }
    }
}
