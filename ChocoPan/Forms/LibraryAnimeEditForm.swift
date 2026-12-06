import SwiftData
import SwiftUI


struct LibraryAnimeEditForm: View {
    @Bindable var anime: Anime
    var onDelete: () -> Void = {}

    @Environment(\.modelContext) private var context

    @State private var isRematching = false
    @State private var isConfirmingDelete = false
    @State private var deletesOnDisappear = false
    @State private var matchNotice: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                header

                if isRematching {
                    MalRematchCard(
                        anime: anime,
                        onCancel: { isRematching = false },
                        onPick: rematch
                    )
                } else {
                    details
                    myAnimeList
                    removal
                }
            }
            .padding(80)
        }
        .onChange(of: anime.title) { old, new in
            if anime.shownTitle == old { anime.shownTitle = new }
        }
        .alert("Delete this anime?", isPresented: $isConfirmingDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deletesOnDisappear = true
                onDelete()
            }
        } message: {
            Text("This removes \(anime.shownTitle) and its watch history from the app. The folder in the share will not be touched.")
        }
        .onDisappear {
            if deletesOnDisappear { context.delete(anime) }
            try? context.save()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Anime Settings")
                .font(.largeTitle)
                .fontWeight(.semibold)

            Text(anime.shownTitle)
                .font(.title3)
                .lineLimit(1)

            Label(anime.folderPath, systemImage: "folder")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }


    private var details: some View {
        SettingsCard(title: "Details") {
            SettingsRow(title: "Title") {
                TextField("Title", text: $anime.title)
            }

            SettingsRow(
                title: "Shown Title",
                detail: "What the library and player display."
            ) {
                Picker("Shown Title", selection: $anime.shownTitle) {
                    ForEach(shownTitleOptions, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.menu)
            }

            SettingsRow(title: "Year") {
                TextField("Year", value: $anime.year, format: .number.grouping(.never))
                    .keyboardType(.numberPad)
            }

            SettingsRow(title: "Season") {
                Picker("Season", selection: season) {
                    ForEach(options(LookupOptions.seasons, including: season.wrappedValue), id: \.self) {
                        Text($0.capitalized).tag($0)
                    }
                }
                .pickerStyle(.segmented)
            }

            SettingsRow(title: "Media Type") {
                Picker("Media Type", selection: mediaType) {
                    ForEach(options(LookupOptions.mediaTypes, including: mediaType.wrappedValue), id: \.self) {
                        Text(mediaTypeLabel($0)).tag($0)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var shownTitleOptions: [String] {
        let candidates = [anime.title, anime.titleShort, anime.titleRomanized, anime.titleKana, anime.folderName]
        var seen = Set<String>()
        var options = candidates
            .compactMap { $0 }
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty && seen.insert($0).inserted }

        if !seen.contains(anime.shownTitle) {
            options.insert(anime.shownTitle, at: 0)
        }
        return options
    }

    /// The API's names are not guaranteed to be lowercase; the lookup lists are.
    private var season: Binding<String> {
        Binding { anime.seasonName.lowercased() } set: { anime.seasonName = $0 }
    }

    private var mediaType: Binding<String> {
        Binding { anime.mediaTypeName.lowercased() } set: { anime.mediaTypeName = $0 }
    }

    private func options(_ lookup: [String], including current: String) -> [String] {
        lookup.contains(current) ? lookup : lookup + [current]
    }

  

    private var myAnimeList: some View {
        SettingsCard(title: "MyAnimeList") {
            VStack(alignment: .leading, spacing: 8) {
                Label(linkStatus, systemImage: anime.IsLinkedToMal ? "link" : "link.badge.plus")
                    .font(.headline)

                Text(matchNotice ?? "Search for the right show when this one was matched wrong, or never matched at all.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Button {
                matchNotice = nil
                isRematching = true
            } label: {
                Label("MAL Re-match", systemImage: "magnifyingglass")
            }
        }
    }

    private var linkStatus: String {
        guard let malId = anime.malId else {
            return anime.metadataState.needsAttention ? "Not matched · needs review" : "Not matched"
        }
        return "Linked to MAL #\(malId)"
    }

    private func rematch(_ result: AnimeSearchResult) {
        AnimeImporter.apply(result.payload, to: anime)
        try? context.save()
        matchNotice = "Matched to \(result.title)."
        isRematching = false
    }


    private var removal: some View {
        SettingsCard(title: "Remove") {
            Text("Takes the show out of the library along with its watch history.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button("Delete Anime", role: .destructive) {
                isConfirmingDelete = true
            }
        }
    }
}

private func mediaTypeLabel(_ name: String) -> String {
    switch name.lowercased() {
    case "tv", "ova", "ona": name.uppercased()
    default: name.capitalized
    }
}

private struct TrackPreferenceEditor: View {
    let title: String
    @Binding var descriptor: String?

    private enum Mode: Hashable {
        case automatic, off, preferred
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsRow(title: title, detail: detail) {
                Picker(title, selection: mode) {
                    Text("Automatic").tag(Mode.automatic)
                    Text("Off").tag(Mode.off)
                    Text("Preferred").tag(Mode.preferred)
                }
                .pickerStyle(.segmented)
            }

            if mode.wrappedValue == .preferred {
                HStack(spacing: 20) {
                    TextField("Language (jpn, eng…)", text: language)
                    TextField("Track Name", text: trackName)
                }
            }
        }
    }

    private var detail: String {
        switch mode.wrappedValue {
        case .automatic: "Whatever the file marks as default."
        case .off: "Always start with this track off."
        case .preferred: "Matched by language and name, then either one."
        }
    }

    private var preference: TrackPreference? {
        TrackPreference(descriptor: descriptor)
    }

    private var named: (lang: String?, title: String?) {
        guard case .named(let lang, let title) = preference else { return (nil, nil) }
        return (lang, title)
    }

    private var mode: Binding<Mode> {
        Binding {
            switch preference {
            case nil: .automatic
            case .off: .off
            case .named: .preferred
            }
        } set: { mode in
            switch mode {
            case .automatic: descriptor = nil
            case .off: descriptor = TrackPreference.off.descriptor
            case .preferred:
                if case .named = preference { return }
                descriptor = TrackPreference.named(lang: nil, title: nil).descriptor
            }
        }
    }

    private var language: Binding<String> {
        Binding { named.lang ?? "" } set: { store(lang: cleaned($0), title: named.title) }
    }

    private var trackName: Binding<String> {
        Binding { named.title ?? "" } set: { store(lang: named.lang, title: cleaned($0)) }
    }

    private func store(lang: String?, title: String?) {
        descriptor = TrackPreference.named(lang: lang, title: title).descriptor
    }

    private func cleaned(_ text: String) -> String? {
        let value = text.replacingOccurrences(of: "|", with: "").trimmingCharacters(in: .whitespaces)
        return value.isEmpty ? nil : value
    }
}



private struct MalRematchCard: View {
    let anime: Anime
    let onCancel: () -> Void
    let onPick: (AnimeSearchResult) -> Void

    @State private var query: String
    @State private var phase: Phase = .idle
    @State private var searchTask: Task<Void, Never>?
    @FocusState private var isQueryFocused: Bool

    private enum Phase {
        case idle
        case searching
        case results([AnimeSearchResult], searchedWeb: Bool)
        case failed(String)
    }

    init(anime: Anime, onCancel: @escaping () -> Void, onPick: @escaping (AnimeSearchResult) -> Void) {
        self.anime = anime
        self.onCancel = onCancel
        self.onPick = onPick
        _query = State(initialValue: FolderTitleCleaner.searchTitle(from: anime.folderName))
    }

    var body: some View {
        SettingsCard(title: "MAL Re-match") {
            Text(stepCaption)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 20) {
                TextField("Anime title", text: $query)
                    .focused($isQueryFocused)
                    .submitLabel(.search)
                    .onSubmit { search(forceWeb: false) }

                Button {
                    search(forceWeb: false)
                } label: {
                    Label("Search", systemImage: "magnifyingglass")
                }
                .disabled(trimmedQuery.isEmpty)

                Button("Cancel", action: cancel)
            }

            content
        }
        .onAppear { isQueryFocused = true }
        .onDisappear { searchTask?.cancel() }
        .onExitCommand(perform: cancel)
    }

    @ViewBuilder
    private var content: some View {
        switch phase {
        case .idle:
            EmptyView()

        case .searching:
            HStack(spacing: 16) {
                ProgressView()
                Text("Searching…")
                    .foregroundStyle(.secondary)
            }

        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.orange)

        case .results(let results, let searchedWeb):
            if results.isEmpty {
                Text("No shows matched “\(trimmedQuery)”.")
                    .foregroundStyle(.secondary)
            } else {
                LazyVStack(alignment: .leading, spacing: 24) {
                    ForEach(results) { result in
                        SearchResultRow(result: result, isCurrent: result.malId == anime.malId) {
                            if searchedWeb { Self.requestServerSync(malId: result.malId) }
                            onPick(result)
                        }
                    }
                }
            }

            if !searchedWeb {
                Button {
                    search(forceWeb: true)
                } label: {
                    Label("Not here? Search MyAnimeList directly", systemImage: "globe")
                }
            }
        }
    }

    private var stepCaption: String {
        switch phase {
        case .results(let results, _) where !results.isEmpty:
            "Step 2 of 2 · Pick the show this folder holds. Its title, poster and details replace the current ones."
        default:
            "Step 1 of 2 · Search for the show in \(anime.folderName)."
        }
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func search(forceWeb: Bool) {
        let query = trimmedQuery
        guard !query.isEmpty else { return }

        searchTask?.cancel()
        phase = .searching
        searchTask = Task {
            do {
                let api = AniTrakApiController.shared
                let results = forceWeb
                    ? try await api.searchForceWeb(query: query)
                    : try await api.search(query: query)
                guard !Task.isCancelled else { return }
                phase = .results(results, searchedWeb: forceWeb)
            } catch {
                guard !Task.isCancelled else { return }
                phase = .failed(Self.message(for: error))
            }
        }
    }

    private func cancel() {
        searchTask?.cancel()
        onCancel()
    }

    /// Shows found through the MyAnimeList web search may be new to the AniTrak server,
    /// so ask it to pull the full record. Fire-and-forget: the pick already has its data.
    private static func requestServerSync(malId: Int) {
        guard malId > 0 else { return }
        Task.detached(priority: .utility) {
            do {
                _ = try await AniTrakApiController.shared.syncAnime(malId: malId)
            } catch {
                print("AniTrak sync for MAL #\(malId) failed: \(error)")
            }
        }
    }

    private static func message(for error: Error) -> String {
        if let apiError = error as? AniTrakApiError {
            return "Search failed: \(apiError.description)."
        }
        return "Search failed: \(error.localizedDescription)"
    }
}

private struct SearchResultRow: View {
    let result: AnimeSearchResult
    let isCurrent: Bool
    let onSelect: () -> Void

    private static let posterWidth: CGFloat = 120
    private var posterHeight: CGFloat { Self.posterWidth * 3 / 2 }

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 28) {
                poster
                    .frame(width: Self.posterWidth, height: posterHeight)
                    .clipShape(.rect(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 8) {
                    Text(result.displayTitle)
                        .font(.headline)
                        .lineLimit(2)

                    if result.displayTitle != result.title {
                        Text(result.title)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Text(released)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                if isCurrent {
                    Label("Current", systemImage: "checkmark.circle.fill")
                        .font(.callout)
                        .foregroundStyle(.green)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.card)
    }

    @ViewBuilder
    private var poster: some View {
        if let url = result.poster.flatMap({ URL(string: $0) }) {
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
                .foregroundStyle(.secondary)
        }
    }

    private var released: String {
        let season = result.seasonName.flatMap { $0.lowercased() == "unknown" ? nil : $0.capitalized }
        let year = result.year > 0 ? FormatYear(year: result.year) : nil
        let type = result.mediaTypeName.flatMap { $0.lowercased() == "unknown" ? nil : mediaTypeLabel($0) }
        let episodes = result.episodeCount > 0
            ? "\(result.episodeCount) Episode\(result.episodeCount == 1 ? "" : "s")"
            : nil
        return [season, year, type, episodes].compactMap { $0 }.joined(separator: " · ")
    }
}

#Preview {
    NavigationStack {
        LibraryAnimeEditForm(
            anime: Anime(
                folderPath: "Anime/Madoka",
                folderName: "[Group] Madoka Magica (BD 1080p)",
                title: "Mahou Shoujo Madoka★Magica",
                titleShort: "Madoka Magica",
                titleRomanized: "Mahou Shoujo Madoka Magica",
                year: 2011,
                episodeCount: 12,
                seasonName: "winter",
                mediaTypeName: "tv",
                preferredAudioTrack: "jpn|",
                preferredSubTrack: "eng|Full Subs"
            )
        )
    }
    .modelContainer(ChocoPanModelContainer.preview)
}
