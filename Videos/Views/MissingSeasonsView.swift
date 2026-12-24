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
        mediaItems.filter { item in

            // Only TV shows with missing seasons.
            guard item.type == .tvShow,
                  !item.missingSeasonNumbers.isEmpty
            else {
                return false
            }

            let query = debouncedSearchText.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            // Include all matching shows when search is empty.
            guard !query.isEmpty else {
                return true
            }

            return item.title.localizedStandardContains(query)
        }
    }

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
                
                List {
                    ForEach(matchingShows, id: \.persistentModelID) { item in
                        HStack {
                            Text(item.title)
                                .font(.body)
                            
                            Spacer()
                            
                            Text("Missing: \(item.missingSeasonNumbers.sorted().map(String.init).joined(separator: ", "))")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        .padding(.vertical, 1)
                    }
                    
                    if matchingShows.isEmpty {
                        ContentUnavailableView.search(
                            text: debouncedSearchText
                        )
                    }
                }
                .listStyle(.plain)
                .searchable(
                    text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Search TV shows"
                )
            }
            .navigationTitle("") // Needed but set to blank to not get a duplicate
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Missing Seasons")
                        .font(.title.bold())
                        .foregroundStyle(.white) // Title color
                }
            }
            .toolbarBackground(.orange, for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .debouncedSearch(
                text: searchText,
                debouncedText: $debouncedSearchText
            )
        }
    }

    // MARK: - Header

    private var headerText: some View {
        Group {
            if matchingShows.count > 0 {
                Text("Showing \(matchingShows.count.formatted()) of \(tvShowCount.formatted()) videos")
            } else {
                Text("\(tvShowCount.formatted()) videos")
            }
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
    }
}

#Preview {
    NavigationStack {
        MissingSeasonsView()
    }
    .modelContainer(PreviewData.container)
}
