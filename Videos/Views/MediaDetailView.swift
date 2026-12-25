//
//  MediaDetailView.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import SwiftData
import SwiftUI

struct MediaDetailView: View {
    @Bindable var item: MediaItem
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        Form {
            // MARK: - Basic Info

            Section("Details") {
                if item.type == .tvShow {
                    HStack {
                        Text("Series")
                        Spacer()
                        if item.isCompleteSeries {
                            BadgeView(text: "COMPLETE", style: .good)
                        } else {
                            BadgeView(text: "INCOMPLETE", style: .bad)
                        }
                    }
                }
                
                if let year = item.releaseYear {
                    LabeledContent("Release year", value: String(year))
                }

                if item.type == .movie {
                    LabeledContent(
                        item.hasUnknownSeasonDiscs ? "Known Discs" : "Total Discs",
                        value: item.totalDiscCount.map(String.init) ?? "Unknown"
                    )
                } else {
                    LabeledContent(
                        item.hasUnknownSeasonDiscs ? "Known Discs" : "Total Discs",
                        value: item.totalDiscCount.map(String.init) ?? "Unknown"
                    )
                }

                if item.copies > 1 {
                    LabeledContent("Copies", value: item.copies, format: .number)
                }

                HStack {
                    if item.formats.isEmpty {
                        LabeledContent("Formats", value: "Unknown")
                    } else {
                        LabeledContent("Formats") {
                            FormatBadgeList(formats: item.formats, alignment: .trailing)
                        }
                    }

                }

                if item.type != .movie {
                    if !item.isCompleteSeries {
                        HStack {
                            Text("Missing Seasons")

                            Spacer()

                            if !item.missingSeasonNumbers.isEmpty {
                                Text(item.missingSeasonNumbers.map(String.init).joined(separator: ", "))
                                    .foregroundStyle(.secondary)
                                    .foregroundStyle(
                                        item.isCompleteSeries
                                            ? .green : (item.missingSeasonNumbers.isEmpty ? .orange : .red)
                                    )
                            } else {
                                Text("Unknown")
                                    .foregroundStyle(.secondary)
                                    .foregroundStyle(
                                        item.isCompleteSeries
                                            ? .green : (item.missingSeasonNumbers.isEmpty ? .orange : .red)
                                    )
                            }
                        }
                    }
                }
            }

            // MARK: - Seasons (TV Shows Only)

            if item.type == .tvShow {
                Section {
                    ForEach(item.sortedSeasons) { season in
                        NavigationLink {
                            SeasonDetailView(season: season)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(season.displayName)
                                        .font(.headline)

                                    if let discs = season.knownDiscCount {
                                        Text(discs == 1 ? "1 Disc" : "\(discs) Discs")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    } else {
                                        Text("Disc count unknown")
                                            .font(.caption)
                                            .foregroundStyle(.tertiary)
                                    }
                                }

                                Spacer()

                                FormatBadgeList(formats: season.formats, alignment: .trailing)
                                
                                if season.isCompleteSeason {
                                    BadgeView(text: "COMPLETE", style: .good)
                                } else {
                                    BadgeView(text: "INCOMPLETE", style: .bad)
                                }
                            }
                        }
                    }
                    .onDelete(perform: deleteSeasons)

                    Button("Add Season", systemImage: "plus") {
                        addNextSeason()
                    }
                } header: {
                    Text("Seasons (\(item.seasons.count))")
                }
            }

            // MARK: - Notes
            Section("Notes") {
                TextField("Add notes (edition, slipcover, sealed, etc.)", text: $item.notes, axis: .vertical)
                    .lineLimit(3...8)
            }
        }
        .navigationTitle(item.title.isEmpty ? "Details" : item.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Helpers
    private func formatBinding(for format: MediaFormat) -> Binding<Bool> {
        Binding(
            get: { item.formats.contains(format) },
            set: { isOwned in
                if isOwned { item.formats.insert(format) } else { item.formats.remove(format) }
            }
        )
    }

    private func addNextSeason() {
        let nextNumber = (item.seasons.map(\.seasonNumber).max() ?? 0) + 1
        let newSeason = Season(seasonNumber: nextNumber, formats: [.bluRay])
        item.seasons.append(newSeason)
    }

    private func deleteSeasons(at offsets: IndexSet) {
        let sorted = item.sortedSeasons
        for index in offsets {
            let seasonToDelete = sorted[index]
            if let actualIndex = item.seasons.firstIndex(of: seasonToDelete) {
                item.seasons.remove(at: actualIndex)
            }
            modelContext.delete(seasonToDelete)
        }
    }

    private var missingSeasonSummary: String {
        if item.isCompleteSeries {
            return "Complete"
        } else if !item.missingSeasonNumbers.isEmpty {
            return "Missing: Seasons: " + item.missingSeasonNumbers.map(String.init).joined(separator: ", ")
        } else {
            return "Missing: Unknown seasons"
        }
    }
}

#Preview("Movie") {
    MediaDetailView(item: PreviewData.movie3)
        .modelContainer(PreviewData.container)
}

#Preview("TV Show") {
    MediaDetailView(item: PreviewData.tvShow1)
        .modelContainer(PreviewData.container)
}

#Preview("Box Set") {
    MediaDetailView(item: PreviewData.box1)
        .modelContainer(PreviewData.container)
}

#Preview("3rd Rock") {
    MediaDetailView(item: PreviewData.tvShow4)
        .modelContainer(PreviewData.container)
}
