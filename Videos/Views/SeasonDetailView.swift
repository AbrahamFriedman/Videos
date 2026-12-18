//
//  SeasonDetailView.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import SwiftUI
import SwiftData

//struct SeasonDetailView: View {
//    @Bindable var season: Season
//
//    var body: some View {
//        Form {
//            Section("Season Info") {
//                Stepper("Season \(season.seasonNumber)", value: $season.seasonNumber, in: 1...50)
//                OptionalDiscStepper(title: "Known Disc Count", discCount: $season.knownDiscCount)
//            }
//
//            Section("Formats Owned") {
//                ForEach(MediaFormat.allCases) { format in
//                    Toggle(format.displayName, isOn: Binding(
//                        get: { season.formats.contains(format) },
//                        set: { isOwned in
//                            if isOwned { season.formats.insert(format) }
//                            else { season.formats.remove(format) }
//                        }
//                    ))
//                }
//            }
//
//            Section("Season Notes") {
//                TextField("Notes for Season \(season.seasonNumber)", text: $season.notes, axis: .vertical)
//                    .lineLimit(3...8)
//            }
//        }
//        .navigationTitle(season.displayName)
//    }
//}

struct SeasonDetailView: View {
    let season: Season

    var body: some View {
        List {
            Section("Season") {
                LabeledContent("Format", value: season.formats.map(\.displayName).sorted().joined(separator: ", ").isEmpty
                    ? "Not specified"
                    : season.formats.map(\.displayName).sorted().joined(separator: ", "))
                if let discs = season.knownDiscCount {
                    LabeledContent("Discs", value: "\(discs)")
                }
                if !season.notes.isEmpty {
                    Text(season.notes)
                }
            }

            if !season.sortedEpisodes.isEmpty {
                Section("Episodes") {
                    ForEach(season.sortedEpisodes, id: \.persistentModelID) { episode in
                        HStack {
                            Text(episode.displayName)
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

