import Foundation
import SwiftData

@MainActor
@Observable
final class LibraryRescanner {
    static let shared = LibraryRescanner()

    enum Mode {

        case episodes
        case full
    }

    enum Phase: Equatable {
        case idle
        case connecting
        case listing(done: Int, total: Int)
        case matching
        case finished(String)
        case failed(String)
    }

    private(set) var phase: Phase = .idle

    var isRunning: Bool {
        switch phase {
        case .idle, .finished, .failed: false
        default: true
        }
    }

    var statusMessage: String? {
        switch phase {
        case .idle: nil
        case .connecting: "Connecting…"
        case .listing(let done, let total) where total > 0: "Checking \(done) of \(total) shows…"
        case .listing: "Looking through your share…"
        case .matching: "Matching new shows…"
        case .finished(let summary): summary
        case .failed(let message): message
        }
    }

    private init() {}

    func rescan(_ source: LibrarySource, mode: Mode, context: ModelContext) async {
        guard !isRunning else { return }
        phase = .connecting

        let host = source.host ?? ""
        let session: SMBSession
        do {
            session = try SMBSession.make(for: source, timeout: SMBSession.browseTimeout)
            try await session.connect(share: source.share)
        } catch {
            phase = .failed(SetupError.from(error, host: host, share: source.share).description)
            return
        }

        do {
            let result: Result
            switch mode {
            case .episodes: result = try await scanEpisodes(source: source, session: session, context: context)
            case .full: result = try await scanFull(source: source, session: session, context: context)
            }

            source.lastScanDate = .now
            ChocoPanSettings.shared(in: context).lastScanDate = .now
            try context.save()

            if result.newShows > 0 {
                phase = .matching
                await LibrarySetupCoordinator.retryPending(context: context)
            }

            phase = .finished(Self.summary(result, mode: mode))
        } catch {
            try? context.save()
            phase = .failed(SetupError.from(error, host: host, share: source.share).description)
        }

        await session.disconnect()
    }

 

    private struct Result {
        var newShows = 0
        var newEpisodes = 0
    }

    private func scanEpisodes(
        source: LibrarySource,
        session: SMBSession,
        context: ModelContext
    ) async throws -> Result {
        let shows = source.anime.filter { $0.missingSince == nil }
        var result = Result()

        phase = .listing(done: 0, total: shows.count)

        for (index, anime) in shows.enumerated() {
            try Task.checkCancellation()

            let folder = ScannedFolder(name: anime.folderName, path: anime.folderPath, modified: nil)
            do {
                let files = try await SMBLibraryScanner.scanEpisodes(session: session, folder: folder)
                result.newEpisodes += merge(files, into: anime, context: context)
            } catch let error as POSIXError where error.code == .ENOENT {
            }

            phase = .listing(done: index + 1, total: shows.count)
        }

        return result
    }

    private func scanFull(
        source: LibrarySource,
        session: SMBSession,
        context: ModelContext
    ) async throws -> Result {
        phase = .listing(done: 0, total: 0)
        let folders = try await SMBLibraryScanner.scanAll(session: session, rootPath: source.rootPath)
        try Task.checkCancellation()

        let existing = Dictionary(
            source.anime.map { ($0.folderPath, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        var nextUnresolvedNumber = (source.anime.compactMap(\.unresolvedNumber).max() ?? 0) + 1
        var result = Result()

        for folder in folders {
            if let anime = existing[folder.path] {
                result.newEpisodes += merge(folder.files, into: anime, context: context)
                anime.missingSince = nil
                continue
            }

            let anime = Anime.unresolved(
                folderPath: folder.path,
                folderName: folder.name,
                number: nextUnresolvedNumber,
                state: .pending,
                folderModifiedDate: folder.modified,
                episodeCount: folder.files.count,
                source: source
            )
            context.insert(anime)
            nextUnresolvedNumber += 1

            for file in folder.files {
                context.insert(episode(from: file, anime: anime))
            }

            result.newShows += 1
            result.newEpisodes += folder.files.count
        }

        return result
    }


    private func merge(_ files: [ScannedFile], into anime: Anime, context: ModelContext) -> Int {
        let known = Set(anime.episodes.map(\.relativeFilePath))
        let added = files.filter { !known.contains($0.relativePath) }

        for file in added {
            context.insert(episode(from: file, anime: anime))
        }
        return added.count
    }

    private func episode(from file: ScannedFile, anime: Anime) -> AnimeEpisode {
        AnimeEpisode(
            fileName: file.name,
            relativeFilePath: file.relativePath,
            fileSize: file.size,
            fileModified: file.modified,
            episodeNumber: file.episodeNumber,
            anime: anime
        )
    }

    private static func summary(_ result: Result, mode: Mode) -> String {
        let episodes = "\(result.newEpisodes) new episode\(result.newEpisodes == 1 ? "" : "s")"

        switch mode {
        case .episodes:
            return result.newEpisodes == 0 ? "No new episodes." : "Found \(episodes)."
        case .full:
            guard result.newShows + result.newEpisodes > 0 else { return "No new shows or episodes." }
            let shows = "\(result.newShows) new show\(result.newShows == 1 ? "" : "s")"
            return "Found \(shows) and \(episodes)."
        }
    }
}
