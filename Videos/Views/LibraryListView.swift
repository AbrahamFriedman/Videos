//
//  LibraryListView.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import SwiftData
import SwiftUI

struct LibraryListView: View {
    @Query(sort: \MediaItem.title) private var mediaItems: [MediaItem]
    @Environment(\.modelContext) private var modelContext

    @State private var searchText = ""
    @State private var debouncedSearchText = ""
    @State private var showingAddSheet = false

    private var filteredItems: [MediaItem] {
        let query = debouncedSearchText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else {
            return mediaItems
        }

        return mediaItems.filter { $0.title.localizedStandardContains(query) }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredItems) { item in
                    NavigationLink(value: item) {
                        MediaRowView(item: item)
                    }
                }
                .onDelete(perform: deleteItems)
            }
            .navigationTitle("") // Needed but set to blank to not get a duplicate
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Video Library")
                        .font(.title.bold())
                        .foregroundStyle(.white) // Title color
                }
            }
            .toolbarBackground(.green, for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .searchable(text: $searchText, prompt: "Search titles")
            .debouncedSearch(
                text: searchText,
                debouncedText: $debouncedSearchText
            )
            .overlay {
                if mediaItems.isEmpty {
                    ContentUnavailableView(
                        "No Videos Yet",
                        systemImage: "film.stack",
                        description: Text("Tap the + button to add your first movie or TV show.")
                    )
                } else if filteredItems.isEmpty {
                    ContentUnavailableView.search(text: debouncedSearchText)
                }
            }
            .navigationDestination(for: MediaItem.self) { item in
                MediaDetailView(item: item)
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add", systemImage: "plus") {
                        showingAddSheet = true
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddMediaView()
            }
        }
    }

    private func deleteItems(at offsets: IndexSet) {
        for index in offsets {
            let itemToDelete = filteredItems[index]
            modelContext.delete(itemToDelete)
        }
    }
}

struct MediaRowView: View {
    let item: MediaItem

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    if item.type == .movie {
                        Image(systemName: "movieclapper")
                            .foregroundStyle(.secondary)
                    } else {
                        Image(systemName: "tv")
                            .foregroundStyle(.secondary)
                    }

                    Text(item.title)
                        .font(.headline)
                        .lineLimit(2)
                }

                if item.type == .tvShow && !item.isCompleteSeries {
                    Text(ownedSeasonSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if item.type == .tvShow && !item.isCompleteSeries {
                    Text(missingSeasonSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .foregroundStyle(item.isCompleteSeries ? .green : (item.missingSeasonNumbers.isEmpty ? .orange : .red))
                }
            }

            Spacer()

            VStack(spacing: 4) {
                if item.type == .tvShow {
                    if item.isCompleteSeries {
                        BadgeView(text: "COMPLETE", style: .good)
                    } else {
                        BadgeView(text: "INCOMPLETE", style: .bad)
                    }
                }
            }
        }
    }

    private var ownedSeasonSummary: String {
        let numbers = item.ownedSeasonNumbers
        guard !numbers.isEmpty else { return "No season records" }
        return "In library: Seasons " + numbers.map(String.init).joined(separator: ", ")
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

#Preview("Library") {
    LibraryListView()
        .modelContainer(PreviewData.container)
}

#Preview("MediaRow") {
    MediaRowView(item: PreviewData.tvShow2)
        .modelContainer(PreviewData.container)
}
