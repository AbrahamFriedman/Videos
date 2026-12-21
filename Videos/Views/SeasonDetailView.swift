//
//  SeasonDetailView.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import SwiftData
import SwiftUI

struct SeasonDetailView: View {
    let season: Season

    var body: some View {
        List {
            Section("Season") {
                LabeledContent("Formats:") {
                    FormatBadgeList(formats: season.formats, alignment: .trailing)
                }
                if let discs = season.knownDiscCount {
                    LabeledContent("Discs", value: "\(discs)")
                }
            }

            if !season.sortedEpisodes.isEmpty {
                Section("Episodes") {
                    ForEach(season.sortedEpisodes, id: \.persistentModelID) { episode in
                        HStack {
                            Text("#\(episode.episodeNumber) - " + episode.title)
                            Spacer()
                            if episode.missing {
                                Text("Missing")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.orange)
                            }
                        }
                    }
                }
            }

            Section("Notes") {
                if !season.notes.isEmpty {
                    Text(season.notes)
                } else {
                    Text("None")
                }
            }
        }
        .navigationTitle(season.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("Simple") {
    let season1 = Season(seasonNumber: 1, formats: [.dvd], knownDiscCount: 3)

    SeasonDetailView(season: season1)
        .modelContainer(PreviewData.container)
}

#Preview("Complex") {
    let season2 = Season(seasonNumber: 2, formats: [.dvd, .bluRay, .uhdBluRay], notes: "Haven't watched")

    SeasonDetailView(season: season2)
        .modelContainer(PreviewData.container)
}

#Preview("Multiple") {
    let season3 = Season(
        seasonNumber: 1,
        formats: [.dvd],
        knownDiscCount: 1,
        notes: "",
    )

    SeasonDetailView(season: season3)
        .modelContainer(PreviewData.container)
}

#Preview("Episodes") {
    let season1 = Season(
        seasonNumber: 1,
        formats: [.dvd],
        knownDiscCount: 3,
        notes: "A lot of episodes",
        episodes: [
            Episode(episodeNumber: 1, title: "Starting", missing: true),
            Episode(episodeNumber: 2, title: "Middle", missing: false),
            Episode(episodeNumber: 3, title: "End", missing: false),
        ]
    )

    SeasonDetailView(season: season1)
        .modelContainer(PreviewData.container)
}
