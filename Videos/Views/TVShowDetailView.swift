////
////  TVShowDetailView.swift
////  Videos
////
////  Created by Abraham Friedman on 12/18/26.
////
//
//import SwiftUI
//import SwiftData
//
//struct TVShowDetailView: View {
//    let show: TVShowCollectionEntry
//
//    private var uniqueSeasons: [Season] {
//        var byNumber: [Int: Season] = [:]
//        for season in show.seasons {
//            if let current = byNumber[season.seasonNumber] {
//                // Prefer a record with a known disc count if an older import duplicated it.
//                if current.knownDiscCount == nil && season.knownDiscCount != nil {
//                    byNumber[season.seasonNumber] = season
//                }
//            } else {
//                byNumber[season.seasonNumber] = season
//            }
//        }
//        return byNumber.values.sorted { $0.seasonNumber < $1.seasonNumber }
//    }
//
//    var body: some View {
//        List {
//            Section {
//                LabeledContent("Status", value: show.statusText)
//                LabeledContent("Seasons in library", value: show.ownedSeasonNumbers.map(String.init).joined(separator: ", ").isEmpty
//                    ? "None recorded"
//                    : show.ownedSeasonNumbers.map(String.init).joined(separator: ", "))
//                if !show.missingSeasonNumbers.isEmpty {
//                    LabeledContent("Missing seasons", value: show.missingSeasonNumbers.map(String.init).joined(separator: ", "))
//                }
//            }
//
//            Section("Seasons (\(uniqueSeasons.count))") {
//                if uniqueSeasons.isEmpty {
//                    ContentUnavailableView("No Seasons Recorded", systemImage: "rectangle.stack")
//                } else {
//                    ForEach(uniqueSeasons, id: \.persistentModelID) { season in
//                        NavigationLink {
//                            SeasonDetailView(season: season)
//                        } label: {
//                            VStack(alignment: .leading, spacing: 4) {
//                                Text(season.displayName)
//                                    .font(.headline)
//                                HStack(spacing: 10) {
//                                    if !season.formats.isEmpty {
//                                        Text(season.formats.map(\.displayName).sorted().joined(separator: ", "))
//                                    }
//                                    if let discs = season.knownDiscCount {
//                                        Text("\(discs) disc\(discs == 1 ? "" : "s")")
//                                    }
//                                }
//                                .font(.caption)
//                                .foregroundStyle(.secondary)
//                                if !season.notes.isEmpty {
//                                    Text(season.notes)
//                                        .font(.caption2)
//                                        .foregroundStyle(.secondary)
//                                        .lineLimit(2)
//                                }
//                            }
//                            .padding(.vertical, 2)
//                        }
//                    }
//                }
//            }
//
//            let notes = Array(Set(show.records.map(\.notes).filter { !$0.isEmpty })).sorted()
//            if !notes.isEmpty {
//                Section("Show Notes") {
//                    ForEach(notes, id: \.self) { note in
//                        Text(note).font(.subheadline)
//                    }
//                }
//            }
//        }
//        .navigationTitle(show.title)
//        .navigationBarTitleDisplayMode(.inline)
//    }
//}
