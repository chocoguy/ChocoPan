import SwiftData
import SwiftUI

struct LibraryAnimeForm: View {
    let anime: Anime
    var onPlay: (AnimeEpisode) -> Void = { _ in }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var settingsRecords: [ChocoPanSettings]

    @State private var isEditing = false

    private static let posterWidth: CGFloat = 300
    private var posterHeight: CGFloat { Self.posterWidth * 3 / 2 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 44) {
                header
                episodeGrid
            }
            .padding(60)
        }
        .navigationDestination(isPresented: $isEditing) {
            LibraryAnimeEditForm(anime: anime) { dismiss() }
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 36) {
            poster
                .frame(width: Self.posterWidth, height: posterHeight)
                .clipShape(.rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 8) {
                Text(anime.shownTitle)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)

                ForEach(metaLines, id: \.self) { line in
                    Text(line)
                        .font(.title3)
                }

                if let synopsis = anime.synopsis?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !synopsis.isEmpty {
                    Text(synopsis)
                        .font(.body)
                        .lineLimit(4)
                        .multilineTextAlignment(.leading)
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.regularMaterial, in: .rect(cornerRadius: 12))
                        .padding(.top, 8)
                }
            }

            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var poster: some View {
        if let url = anime.posterSource {
            CachedImage(posterURL: url) { posterPlaceholder }
                .aspectRatio(contentMode: .fill)
        } else {
            posterPlaceholder
        }
    }

    private var posterPlaceholder: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            Image(systemName: "film.stack")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
        }
    }

    private var metaLines: [String] {
        var lines: [String] = []

        let season = anime.seasonName.lowercased() == "unknown" ? nil : anime.seasonName.capitalized
        let year = anime.year > 0 ? FormatYear(year: anime.year) : nil
        let released = [season, year].compactMap { $0 }.joined(separator: " - ")
        if !released.isEmpty { lines.append(released) }

        let count = anime.episodeCount > 0 ? anime.episodeCount : anime.episodes.count
        if count > 0 { lines.append("\(count) Episode\(count == 1 ? "" : "s")") }

        if !anime.studios.isEmpty {
            lines.append("Studios: \(anime.studios.joined(separator: ", "))")
        }
        // Tags hidden: long tag lists push the header down and hide the nav bar.
        // if !anime.tags.isEmpty {
        //     lines.append("Tags: \(anime.tags.joined(separator: " | "))")
        // }

        return lines
    }

    @ViewBuilder
    private var episodeGrid: some View {
        let episodes = anime.orderedEpisodes

        if episodes.isEmpty {
            Label("No episode files in this folder", systemImage: "film.stack")
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }

        LazyVGrid(columns: columns, alignment: .leading, spacing: 36) {
            ForEach(episodes) { episode in
                EpisodeCard(
                    episode: episode,
                    thumbnailSource: thumbnailSource,
                    thumbnailWidth: thumbnailWidth
                ) {
                    onPlay(episode)
                }
            }

   
            AnimeSettingsCard { isEditing = true }
        }
    }

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: EpisodeCard.width), spacing: 28, alignment: .top)]
    }

    /// From the query, not a fetch per access: views read this several times per render.
    private var settings: ChocoPanSettings {
        settingsRecords.first ?? ChocoPanSettings.shared(in: context)
    }

    private var thumbnailWidth: Int { settings.thumbnailMaxWidth }

    private var thumbnailSource: ThumbnailSource? {
        guard settings.generateThumbnailsOnScan, let source = anime.source else { return nil }
        return ThumbnailSource(source)
    }
}

struct AnimeSettingsCard: View {
    let onOpen: () -> Void

    private var height: CGFloat { EpisodeCard.width * 9 / 16 }

    var body: some View {
        VStack(spacing: 10) {
            Button(action: onOpen) {
                ZStack {
                    Rectangle().fill(.quaternary)
                    Image(systemName: "gearshape.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                }
                .frame(width: EpisodeCard.width, height: height)
                .clipShape(.rect(cornerRadius: 10))
            }
            .buttonStyle(.card)

            Text("Anime Settings")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(width: EpisodeCard.width)
    }
}


struct EpisodeCard: View {
    let episode: AnimeEpisode
    var thumbnailSource: ThumbnailSource?
    var thumbnailWidth: Int = 640
    let onPlay: () -> Void

    static let width: CGFloat = 420
    private var height: CGFloat { Self.width * 9 / 16 }

    var body: some View {
        VStack(spacing: 10) {
            Button(action: onPlay) {
                thumbnail
                    .frame(width: Self.width, height: height)
                    .clipShape(.rect(cornerRadius: 10))
                    .overlay(alignment: .bottom) { progress }
            }
            .buttonStyle(.card)

            HStack(spacing: 8) {
                Text(caption)
                    .font(.callout)
                    .foregroundStyle(.secondary)

                if episode.watched {
                    Image(systemName: "checkmark.square.fill")
                        .foregroundStyle(.green)
                }
            }
        }
        .frame(width: Self.width)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let thumbnailSource, !episode.thumbnailUnavailable {
            CachedImage(
                episode: episode,
                source: thumbnailSource,
                maxWidth: thumbnailWidth,
                onFailure: { error in
                    if (error as? ThumbnailError)?.isPermanent == true {
                        episode.thumbnailUnavailable = true
                    }
                }
            ) {
                thumbnailPlaceholder
            }
            .aspectRatio(contentMode: .fill)
        } else {
            thumbnailPlaceholder
        }
    }

    private var thumbnailPlaceholder: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            Image(systemName: "play.rectangle")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var progress: some View {
        if !episode.watched, episode.playbackPositionSeconds > 0, episode.episodeLengthSeconds > 0 {
            GeometryReader { proxy in
                let fraction = min(1, episode.playbackPositionSeconds / episode.episodeLengthSeconds)
                Rectangle()
                    .fill(.tint)
                    .frame(width: proxy.size.width * fraction)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .frame(height: 6)
        }
    }

    private var caption: String {
        let label = episode.displayLabel
        guard episode.episodeLengthSeconds > 0 else { return label }
        return "\(label) | \(FormatDuration(seconds: episode.episodeLengthSeconds))"
    }
}

