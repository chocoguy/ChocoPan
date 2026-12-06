import SwiftData
import SwiftUI

/// A throwaway library for the demo: one show and one episode in a store that is never written to disk,
/// so the real player can save progress and settings without touching the user's library.
@MainActor
final class DemoLibrary {
    let container: ModelContainer
    let episode: AnimeEpisode

    init() {
        container = ChocoPanModelContainer.inMemoryContainer(named: "Demo")

        let anime = Anime(
            folderPath: DemoContent.title,
            folderName: DemoContent.title,
            title: DemoContent.title,
            year: DemoContent.year,
            episodeCount: 1,
            seasonName: "unknown",
            mediaTypeName: DemoContent.format,
            studios: [DemoContent.studio],
            synopsis: DemoContent.synopsis,
            metadataState: .matched
        )
        let episode = AnimeEpisode(
            fileName: DemoContent.episodeFileName,
            relativeFilePath: DemoContent.episodeFileName,
            fileSize: 0,
            fileModified: .now,
            episodeNumber: 1,
            episodeLengthSeconds: DemoContent.runtimeSeconds,
            anime: anime
        )
        container.mainContext.insert(anime)
        container.mainContext.insert(episode)
        self.episode = episode
    }
}

/// The real player, streaming the demo video over HTTPS instead of SMB.
struct DemoPlayerView: View {
    let library: DemoLibrary

    var body: some View {
        PlayerView(episode: library.episode, streamURL: DemoContent.videoURL)
            .modelContainer(library.container)
    }
}
