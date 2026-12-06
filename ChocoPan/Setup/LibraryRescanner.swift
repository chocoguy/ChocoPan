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
        var removedEpisodes = 0
        var missingShows = 0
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
                let scanned = try await SMBLibraryScanner.scanEpisodes(session: session, folder: folder)
                merge(scanned, into: anime, context: context, result: &result)
            } catch let error as POSIXError where error.code == .ENOENT {
                markMissing(anime, result: &result)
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
                merge(folder, into: anime, context: context, result: &result)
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

        // Shows whose folder is no longer on the share. They are hidden, not deleted, so their
        // metadata and watch history come back if the folder does.
        let scannedPaths = Set(folders.map(\.path))
        for anime in source.anime where !anime.folderPath.isEmpty && !scannedPaths.contains(anime.folderPath) {
            markMissing(anime, result: &result)
        }

        return result
    }


    /// Brings a show's episodes in line with its folder: adds new files, removes episodes whose
    /// file is gone, and refreshes ones whose file was replaced.
    private func merge(
        _ folder: ScannedFolder,
        into anime: Anime,
        context: ModelContext,
        result: inout Result
    ) {
        let files = folder.files
        anime.missingSince = nil
        // The folder is there but lists no video files: leave the episodes alone rather than
        // emptying the show, so a bad listing can't wipe its watch history.
        guard !files.isEmpty || !folder.unsettledPaths.isEmpty else { return }

        let scanned = Dictionary(files.map { ($0.relativePath, $0) }, uniquingKeysWith: { first, _ in first })
        let existing = anime.episodes
        let known = Set(existing.map(\.relativeFilePath))

        for episode in existing {
            // Still being written (e.g. replaced in place): keep it as-is until it settles.
            if folder.unsettledPaths.contains(episode.relativeFilePath) { continue }

            guard let file = scanned[episode.relativeFilePath] else {
                context.delete(episode)
                result.removedEpisodes += 1
                continue
            }
            if episode.fileSize != file.size
                || abs(episode.fileModified.timeIntervalSince(file.modified)) >= 1 {
                episode.fileSize = file.size
                episode.fileModified = file.modified
                episode.thumbnailUnavailable = false
            }
        }

        for file in files where !known.contains(file.relativePath) {
            context.insert(episode(from: file, anime: anime))
            result.newEpisodes += 1
        }
    }

    private func markMissing(_ anime: Anime, result: inout Result) {
        guard anime.missingSince == nil else { return }
        anime.missingSince = .now
        result.missingShows += 1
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
        func count(_ value: Int, _ noun: String) -> String {
            "\(value) \(noun)\(value == 1 ? "" : "s")"
        }

        var parts: [String] = []
        if result.newShows > 0 { parts.append(count(result.newShows, "new show")) }
        if result.newEpisodes > 0 { parts.append(count(result.newEpisodes, "new episode")) }
        if result.removedEpisodes > 0 { parts.append(count(result.removedEpisodes, "episode") + " removed") }
        if result.missingShows > 0 { parts.append(count(result.missingShows, "show") + " no longer on the share") }

        guard !parts.isEmpty else {
            return mode == .full ? "No new shows or episodes." : "No new episodes."
        }
        return parts.joined(separator: " · ") + "."
    }
}
