//
//  LibraryListView.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import SwiftUI
import SwiftData

struct LibraryListView: View {
    @Query(sort: \MediaItem.title) private var items: [MediaItem]
    @Environment(\.modelContext) private var modelContext
    
    @State private var searchText = ""
    @State private var showingAddSheet = false
    
    private var filteredItems: [MediaItem] {
        guard !searchText.trimmingCharacters(in: .whitespaces).isEmpty else {
            return items
        }
        return items.filter { item in
            item.title.localizedStandardContains(searchText)
        }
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
            .navigationTitle("Videos")
            .searchable(text: $searchText, prompt: "Search titles")
            .overlay {
                if items.isEmpty {
                    ContentUnavailableView(
                        "No Videos Yet",
                        systemImage: "film.stack",
                        description: Text("Tap the + button to add your first movie or TV show.")
                    )
                } else if filteredItems.isEmpty {
                    ContentUnavailableView.search(text: searchText)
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
                    Text(item.title)
                        .font(.headline)
                        .lineLimit(1)
                   
                HStack {
                    if item.type == .movie {
                        Image(systemName: "movieclapper")
                            .foregroundStyle(.secondary)
                    } else {
                        Image(systemName: "tv")
                            .foregroundStyle(.secondary)
                    }
                    
                    Text(item.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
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
}

#Preview("Library") {
    LibraryListView()
        .modelContainer(PreviewData.container)
}

#Preview("MediaRow") {
    MediaRowView(item: PreviewData.show2)
        .modelContainer(PreviewData.container)
}
