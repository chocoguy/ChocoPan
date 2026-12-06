import SwiftData
import SwiftUI

struct LastWatchedForm: View {
    @Query private var librarySources: [LibrarySource]
    @Query(
        filter: #Predicate<AnimeEpisode> { $0.playCount > 0 || $0.playbackPositionSeconds > 0 },
        sort: [SortDescriptor(\AnimeEpisode.lastPlayedDate, order: .reverse)]
    )
    private var history: [AnimeEpisode]
    @Query private var settingsRecords: [ChocoPanSettings]

    @Environment(\.modelContext) private var context

    @State private var path: [Anime] = []
    @State private var playing: AnimeEpisode?

    private static let heroMaxWidth = ImageTier.showCase.maxPixelSize

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if librarySources.isEmpty {
                    NoLibrarySourceView()
                } else if let anime = lastPlayed?.anime, let continuation {
                    showcase(anime: anime, continuation: continuation)
                } else {
                    nothingWatched
                }
            }
            .navigationDestination(for: Anime.self) { show in
                LibraryAnimeForm(anime: show) { playing = $0 }
            }
        }
        .fullScreenCover(item: $playing) { episode in
            PlayerView(episode: episode)
        }
    }

    private var lastPlayed: AnimeEpisode? {
        history.first { episode in
            guard let anime = episode.anime else { return false }
            return anime.missingSince == nil
        }
    }

    private var continuation: Continuation? {
        guard let lastPlayed else { return nil }

        if !lastPlayed.watched {
            let resumes = settings.shouldResume(
                from: lastPlayed.playbackPositionSeconds,
                duration: lastPlayed.episodeLengthSeconds
            )
            return resumes ? .resume(lastPlayed) : .next(lastPlayed)
        }

        if let following = lastPlayed.anime?.episode(after: lastPlayed) {
            return .next(following)
        }
        return .replay(lastPlayed)
    }

    private enum Continuation {
        case resume(AnimeEpisode)
        case next(AnimeEpisode)
        case replay(AnimeEpisode)

        var episode: AnimeEpisode {
            switch self {
            case .resume(let episode), .next(let episode), .replay(let episode): episode
            }
        }
    }



    private func showcase(anime: Anime, continuation: Continuation) -> some View {
        ZStack(alignment: .bottomLeading) {
            hero(for: continuation.episode, anime: anime)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()

            scrim

            details(anime: anime, continuation: continuation)
                .padding(.horizontal, 90)
                .padding(.bottom, 80)
        }
        .ignoresSafeArea()
    }

    private func details(anime: Anime, continuation: Continuation) -> some View {
        HStack(alignment: .bottom, spacing: 60) {
            VStack(alignment: .leading, spacing: 10) {
                if let released = releasedLine(for: anime) {
                    Text(released)
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.8))
                }

                Text(anime.shownTitle)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)

                caption(for: continuation)
            }
            .shadow(color: .black.opacity(0.6), radius: 12, y: 4)

            Spacer(minLength: 0)

            actions(anime: anime, continuation: continuation)
        }
    }

    @ViewBuilder
    private func caption(for continuation: Continuation) -> some View {
        switch continuation {
        case .resume(let episode):
            VStack(alignment: .leading, spacing: 10) {
                Text(resumeLine(for: episode))
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.8))

                if let fraction = episode.progressFraction {
                    ProgressBar(fraction: fraction)
                }
            }
            .padding(.top, 6)

        case .next(let episode):
            Text("Up next · \(episode.displayLabel)")
                .font(.callout)
                .foregroundStyle(.white.opacity(0.8))
                .padding(.top, 6)

        case .replay:
            Text("You have watched every episode")
                .font(.callout)
                .foregroundStyle(.white.opacity(0.8))
                .padding(.top, 6)
        }
    }

    private func actions(anime: Anime, continuation: Continuation) -> some View {
        HStack(spacing: 28) {
            Button {
                playing = continuation.episode
            } label: {
                Label(continuation.episode.shortLabel, systemImage: "play.fill")
                    .frame(minWidth: 180)
            }

            Button {
                path.append(anime)
            } label: {
                Label("Show", systemImage: "arrow.up.forward.app")
                    .frame(minWidth: 180)
            }
        }
        .lineLimit(1)
        .focusSection()
    }

    private func resumeLine(for episode: AnimeEpisode) -> String {
        let remaining = episode.remainingSeconds
        guard remaining > 0 else { return "Resume \(episode.displayLabel)" }
        return "Resume \(episode.displayLabel) · \(FormatDuration(seconds: remaining)) left"
    }

    private func releasedLine(for anime: Anime) -> String? {
        let season = anime.seasonName.lowercased() == "unknown" ? nil : anime.seasonName.capitalized
        let year = anime.year > 0 ? FormatYear(year: anime.year) : nil
        let line = [season, year].compactMap { $0 }.joined(separator: " - ")
        return line.isEmpty ? nil : line
    }

  
    @ViewBuilder
    private func hero(for episode: AnimeEpisode, anime: Anime) -> some View {
        if let thumbnailSource = thumbnailSource(for: anime), !episode.thumbnailUnavailable {
            CachedImage(
                episode: episode,
                source: thumbnailSource,
                maxWidth: Self.heroMaxWidth,
                onFailure: { error in
                    if (error as? ThumbnailError)?.isPermanent == true {
                        episode.thumbnailUnavailable = true
                    }
                }
            ) {
                heroFallback(for: anime)
            }
            .aspectRatio(contentMode: .fill)
        } else {
            heroFallback(for: anime)
        }
    }


    @ViewBuilder
    private func heroFallback(for anime: Anime) -> some View {
        if let url = anime.posterSource {
            CachedImage(posterURL: url) { heroPlaceholder }
                .aspectRatio(contentMode: .fill)
                .blur(radius: 40)
                .overlay(.black.opacity(0.3))
        } else {
            heroPlaceholder
        }
    }

    private var heroPlaceholder: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            Image(systemName: "play.rectangle")
                .font(.system(size: 120))
                .foregroundStyle(.secondary)
        }
    }


    private var scrim: some View {
        LinearGradient(
            stops: [
                .init(color: .black.opacity(0.65), location: 0),
                .init(color: .black.opacity(0.1), location: 0.35),
                .init(color: .black.opacity(0.55), location: 0.75),
                .init(color: .black.opacity(0.9), location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

   

    private var nothingWatched: some View {
        ContentUnavailableView {
            Label("Nothing Watched Yet", systemImage: "play.slash")
        } description: {
            Text("Play an episode from your library and it will show up here.")
        }
    }



    /// From the query, not a fetch per access: views read this several times per render.
    private var settings: ChocoPanSettings {
        settingsRecords.first ?? ChocoPanSettings.shared(in: context)
    }

    private func thumbnailSource(for anime: Anime) -> ThumbnailSource? {
        guard settings.generateThumbnailsOnScan, let source = anime.source else { return nil }
        return ThumbnailSource(source)
    }
}


private struct ProgressBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.25))
                Capsule()
                    .fill(.white)
                    .frame(width: proxy.size.width * fraction)
            }
        }
        .frame(width: 420, height: 8)
    }
}
