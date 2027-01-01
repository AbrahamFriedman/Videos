//
//  MissingSeasonsView.swift
//  Videos
//
//  Created by Abraham Friedman on 12/19/26.
//

import SwiftData
import SwiftUI

struct MissingSeasonsView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \MediaItem.title, order: .forward)
    private var mediaItems: [MediaItem]

    @State private var searchText = ""
    @State private var debouncedSearchText = ""
    @State private var totalItemCount: Int?

    private var tvShowCount: Int {
        mediaItems.filter { $0.type == .tvShow }.count
    }

    // MARK: - Filtered results

    private var matchingShows: [MediaItem] {
        let query = debouncedSearchText
            .trimmingCharacters(in: .whitespacesAndNewlines)

        // Break the search into individual words.
        let searchWords = query
            .split(whereSeparator: { $0.isWhitespace })
            .map { String($0) }

        return mediaItems.filter { item in

            // Only TV shows with missing seasons.
            guard item.type == .tvShow,
                  !item.missingSeasonNumbers.isEmpty
            else {
                return false
            }

            // Include all matching shows when search is empty.
            guard !searchWords.isEmpty else {
                return true
            }

            // Every search word must appear somewhere in the title.
            return searchWords.allSatisfy { word in
                item.title.localizedStandardContains(word)
            }
        }
    }
    
    // MARK: - Orange Color Palette
    private let lightOrange = Color.orange.opacity(0.4)
    private let mediumOrange = Color.orange.opacity(0.08)
    private let darkOrange = Color.orange.opacity(0.06)
    private let headerOrange = Color.orange

    // MARK: - View

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Count displayed above the list.
                HStack {
                    headerText
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.vertical, 10)
                .background(lightOrange)

                List {
                    ForEach(matchingShows, id: \.persistentModelID) { item in
                        HStack {
                            Text(item.title)
                                .font(.body)

                            Spacer()

                            Text(
                                "Missing: \(item.missingSeasonNumbers.sorted().map(String.init).joined(separator: ", "))"
                            )
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                        }
                        .padding(.vertical, 1)
                    }
                    .listRowBackground(mediumOrange)

                    if matchingShows.isEmpty {
                        ContentUnavailableView.search(
                            text: debouncedSearchText
                        )
                    }
                }
                .background(darkOrange)  // Outer list background
                .listStyle(.plain)
                .searchable(
                    text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Search TV shows"
                )
            }
            .navigationTitle("")  // Needed but set to blank to not get a duplicate
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Missing Seasons")
                        .font(.title.bold())
                        .foregroundStyle(.white)  // Title color
                }
            }
            .toolbarBackground(headerOrange, for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .debouncedSearch(
                text: searchText,
                debouncedText: $debouncedSearchText
            )
        }
    }

    // MARK: - Header

    private var headerText: some View {
        Text("Showing \(matchingShows.count.formatted()) of \(tvShowCount.formatted()) TV shows")
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.primary.opacity(0.8))
    }

}

#Preview {
    MissingSeasonsView()
        .modelContainer(PreviewData.container)
}
