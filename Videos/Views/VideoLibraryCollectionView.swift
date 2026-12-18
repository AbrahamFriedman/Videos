import SwiftUI
import SwiftData

/// Collection screen that presents every TV show once, even if older imports
/// created one MediaItem per season. Movies remain individual rows.
///
/// Required MediaItem property from the DOCX importer:
///     var missingSeasonNumbers: [Int] = []
struct VideoLibraryCollectionView: View {
    @Query(sort: \MediaItem.title) private var mediaItems: [MediaItem]
    @State private var searchText = ""

    private var movieItems: [MediaItem] {
        mediaItems
            .filter { $0.type == .movie }
            .filter { searchText.isEmpty || $0.title.localizedCaseInsensitiveContains(searchText) }
    }

    /// Group by normalized title so that legacy data containing separate MediaItem
    /// records for each season still appears as one show row.
    private var showGroups: [TVShowCollectionEntry] {
        let grouped = Dictionary(grouping: mediaItems.filter { $0.type == .tvShow }) { item in
            item.title
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        }

        return grouped.compactMap { key, records in
            let title = records.map(\.title).sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }.first ?? key
            guard searchText.isEmpty || title.localizedCaseInsensitiveContains(searchText) else { return nil }
            return TVShowCollectionEntry(id: key, title: title, records: records)
        }
        .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            List {
                if !movieItems.isEmpty {
                    Section("Movies (\(movieItems.count))") {
                        ForEach(movieItems, id: \.persistentModelID) { movie in
                            NavigationLink {
                                MovieDetailView(movie: movie)
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(movie.title)
                                        .font(.headline)
                                    Text(movie.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                Section("TV Shows (\(showGroups.count))") {
                    if showGroups.isEmpty {
                        ContentUnavailableView(
                            searchText.isEmpty ? "No TV Shows" : "No Matching Shows",
                            systemImage: "tv",
                            description: Text(searchText.isEmpty
                                ? "TV shows in your library will appear here."
                                : "Try a different search term.")
                        )
                    } else {
                        ForEach(showGroups) { show in
                            NavigationLink {
                                TVShowDetailView(show: show)
                            } label: {
                                TVShowCollectionRow(show: show)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Video Library")
            .searchable(text: $searchText, prompt: "Search movies and TV shows")
        }
    }
}

// MARK: - One logical show, potentially backed by multiple legacy MediaItems

private struct TVShowCollectionEntry: Identifiable {
    let id: String
    let title: String
    let records: [MediaItem]

    var seasons: [Season] {
        records.flatMap(\.seasons).sorted { $0.seasonNumber < $1.seasonNumber }
    }

    var ownedSeasonNumbers: [Int] {
        Array(Set(seasons.map(\.seasonNumber))).sorted()
    }

    var missingSeasonNumbers: [Int] {
        Array(Set(records.flatMap(\.missingSeasonNumbers))).sorted()
    }

    /// This is authoritative only when the source explicitly labels the set complete.
    /// An empty missing-season list does not prove that every season is owned.
    var isComplete: Bool {
        records.contains(where: \.isCompleteSeries)
    }

    var statusText: String {
        if isComplete { return "Complete series" }
        if !missingSeasonNumbers.isEmpty {
            return "Missing seasons: " + missingSeasonNumbers.map(String.init).joined(separator: ", ")
        }
        return "Completeness not specified"
    }
}

private struct TVShowCollectionRow: View {
    let show: TVShowCollectionEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(show.title)
                    .font(.headline)
                Spacer(minLength: 8)
                if show.isComplete {
                    Label("Complete", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                } else if !show.missingSeasonNumbers.isEmpty {
                    Label("Missing", systemImage: "exclamationmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                }
            }

            Text(ownedSeasonSummary)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(show.statusText)
                .font(.caption.weight(.medium))
                .foregroundStyle(show.isComplete ? .green : (show.missingSeasonNumbers.isEmpty ? .secondary : .orange))
        }
        .padding(.vertical, 3)
    }

    private var ownedSeasonSummary: String {
        let numbers = show.ownedSeasonNumbers
        guard !numbers.isEmpty else { return "No season records" }
        return "In library: Seasons " + numbers.map(String.init).joined(separator: ", ")
    }
}

// MARK: - Show and season details

private struct TVShowDetailView: View {
    let show: TVShowCollectionEntry

    private var uniqueSeasons: [Season] {
        var byNumber: [Int: Season] = [:]
        for season in show.seasons {
            if let current = byNumber[season.seasonNumber] {
                // Prefer a record with a known disc count if an older import duplicated it.
                if current.knownDiscCount == nil && season.knownDiscCount != nil {
                    byNumber[season.seasonNumber] = season
                }
            } else {
                byNumber[season.seasonNumber] = season
            }
        }
        return byNumber.values.sorted { $0.seasonNumber < $1.seasonNumber }
    }

    var body: some View {
        List {
            Section {
                LabeledContent("Status", value: show.statusText)
                LabeledContent("Seasons in library", value: show.ownedSeasonNumbers.map(String.init).joined(separator: ", ").isEmpty
                    ? "None recorded"
                    : show.ownedSeasonNumbers.map(String.init).joined(separator: ", "))
                if !show.missingSeasonNumbers.isEmpty {
                    LabeledContent("Missing seasons", value: show.missingSeasonNumbers.map(String.init).joined(separator: ", "))
                }
            }

            Section("Seasons (\(uniqueSeasons.count))") {
                if uniqueSeasons.isEmpty {
                    ContentUnavailableView("No Seasons Recorded", systemImage: "rectangle.stack")
                } else {
                    ForEach(uniqueSeasons, id: \.persistentModelID) { season in
                        NavigationLink {
                            SeasonDetailView(season: season)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(season.displayName)
                                    .font(.headline)
                                HStack(spacing: 10) {
                                    if !season.formats.isEmpty {
                                        Text(season.formats.map(\.displayName).sorted().joined(separator: ", "))
                                    }
                                    if let discs = season.knownDiscCount {
                                        Text("\(discs) disc\(discs == 1 ? "" : "s")")
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                if !season.notes.isEmpty {
                                    Text(season.notes)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }

            let notes = Array(Set(show.records.map(\.notes).filter { !$0.isEmpty })).sorted()
            if !notes.isEmpty {
                Section("Show Notes") {
                    ForEach(notes, id: \.self) { note in
                        Text(note).font(.subheadline)
                    }
                }
            }
        }
        .navigationTitle(show.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

//private struct SeasonDetailView: View {
//    let season: Season
//
//    var body: some View {
//        List {
//            Section("Season") {
//                LabeledContent("Format", value: season.formats.map(\.displayName).sorted().joined(separator: ", ").isEmpty
//                    ? "Not specified"
//                    : season.formats.map(\.displayName).sorted().joined(separator: ", "))
//                if let discs = season.knownDiscCount {
//                    LabeledContent("Discs", value: "\(discs)")
//                }
//                if !season.notes.isEmpty {
//                    Text(season.notes)
//                }
//            }
//
//            if !season.sortedEpisodes.isEmpty {
//                Section("Episodes") {
//                    ForEach(season.sortedEpisodes, id: \.persistentModelID) { episode in
//                        HStack {
//                            Text(episode.displayName)
//                            Spacer()
//                            if episode.missing {
//                                Text("Missing")
//                                    .font(.caption.weight(.semibold))
//                                    .foregroundStyle(.orange)
//                            }
//                        }
//                    }
//                }
//            }
//        }
//        .navigationTitle(season.displayName)
//        .navigationBarTitleDisplayMode(.inline)
//    }
//}

private struct MovieDetailView: View {
    let movie: MediaItem

    var body: some View {
        List {
            Section("Movie") {
                if let year = movie.releaseYear {
                    LabeledContent("Release year", value: String(year))
                }
//                LabeledContent("Format", value: movie.displayFormats)
                if let discs = movie.discCount {
                    LabeledContent("Discs", value: String(discs))
                }
                LabeledContent("Copies", value: String(movie.copies))
                if !movie.notes.isEmpty {
                    Text(movie.notes)
                }
            }
        }
        .navigationTitle(movie.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
