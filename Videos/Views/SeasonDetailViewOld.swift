////
////  SeasonDetailView.swift
////  Videos
////
////  Created by Abraham Friedman on 12/16/26.
////
//
//import SwiftUI
//import SwiftData
//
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
//
//#Preview("Simple") {
//    let season1 = Season(seasonNumber: 1, formats: [.dvd], knownDiscCount: 3)
//
//    SeasonDetailView(season: season1)
//        .modelContainer(PreviewData.container)
//}
//
//#Preview("Complex") {
//    let season2 = Season(seasonNumber: 2, formats: [.dvd, .bluRay, .uhdBluRay], notes: "Haven't watched")
//
//    SeasonDetailView(season: season2)
//        .modelContainer(PreviewData.container)
//}
//
//#Preview("Multiple") {
//    let season3 = Season(
//        seasonNumber: 1,
//        formats: [.dvd],
//        knownDiscCount: 1,
//        notes: "",
//        discs: [
//            Disc(discNumber: 1, episodeFrom: 1, episodeTo: 4),
//            Disc(discNumber: 2, episodeFrom: 5, episodeTo: 8),
//            Disc(discNumber: 3, episodeFrom: 9, episodeTo: 12),
//            Disc(discNumber: 4, episodeFrom: 13, episodeTo: 15),
//            Disc(discNumber: 5, episodeFrom: 16, episodeTo: 18),
//            Disc(discNumber: 6, episodeFrom: 19, episodeTo: 21),
//            Disc(discNumber: 7, episodeFrom: 22, episodeTo: 24),
//        ]
//    )
//
//    SeasonDetailView(season: season3)
//        .modelContainer(PreviewData.container)
//}
//
