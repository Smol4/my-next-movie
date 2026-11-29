import SwiftUI

struct MovieDetailSections: View {
    let details: MovieDetails

    var body: some View {
        VStack(alignment: .leading, spacing: spacingExtraLarge) {
            if let address = trailerURL(details) {
                Link(destination: address) {
                    Label("Watch Trailer", systemImage: "play.rectangle")
                }
                .buttonStyle(.borderedProminent)
            }
            if !details.credits.cast.isEmpty {
                section("Cast") {
                    horizontalRow {
                        ForEach(Array(details.credits.cast.prefix(15))) { member in
                            VStack(spacing: spacingSmall) {
                                AsyncImage(url: profileURL(member)) { image in
                                    image.resizable().scaledToFill()
                                } placeholder: {
                                    Image(systemName: "person.fill").foregroundStyle(.secondary)
                                }
                                .frame(width: 66, height: 66)
                                .background(.quaternary)
                                .clipShape(Circle())
                                Text(member.name).font(.caption.bold())
                                Text(member.character).font(.caption2).foregroundStyle(.secondary)
                            }
                            .frame(width: 92)
                            .multilineTextAlignment(.center)
                        }
                    }
                }
            }
            let providers = watchProviders(details, regionCode: watchRegionCode)
            if hasWatchProviders(providers) {
                section("Where to Watch") {
                    providerGroup("Stream", providers.flatrate ?? [])
                    providerGroup("Rent", providers.rent ?? [])
                    providerGroup("Buy", providers.buy ?? [])
                    Text("Streaming data from JustWatch").font(.caption).foregroundStyle(.secondary)
                }
            }
            if !details.recommendations.results.isEmpty {
                section("More Like This") {
                    horizontalRow {
                        ForEach(details.recommendations.results) { movie in
                            NavigationLink(value: movie) {
                                MovieCardView(movie: movie).frame(width: 126)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func providerGroup(_ title: String, _ providers: [WatchProvider]) -> some View {
        if !providers.isEmpty {
            Text(title).font(.subheadline.weight(.semibold))
            horizontalRow {
                ForEach(providers) { provider in
                    VStack(spacing: spacingSmall) {
                        AsyncImage(url: logoURL(provider)) { image in
                            image.resizable().scaledToFit()
                        } placeholder: {
                            Image(systemName: "tv")
                        }
                        .frame(width: 44, height: 44)
                        .clipShape(.rect(cornerRadius: 8))
                        Text(provider.providerName).font(.caption)
                    }
                    .frame(width: 80)
                    .multilineTextAlignment(.center)
                }
            }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: spacingMedium) {
            Text(title).font(.title2.bold())
            content()
        }
    }

    private func horizontalRow<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: spacingMedium, content: content)
        }
    }
}
