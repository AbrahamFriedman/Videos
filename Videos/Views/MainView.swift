//
//  MainView.swift
//  JigsawPuzzles
//
//  Created by Abraham Friedman on 12/8/26.
//

import SwiftData
import SwiftUI

enum Screen: Hashable {
    case collection
    case statistics
}

struct MainView: View {
    @State private var selectedScreen: Screen = .collection
    @State private var errorMessage: String? = nil
    @State private var statusMessage: String? = nil

    @AppStorage("dropboxPath") private var dropboxPath: String =
        "/Videos and DVDs.docx"
    @Environment(\.modelContext) private var modelContext
    @Environment(DropboxFileService.self) private var dropboxFileService

    var body: some View {
//        VideoLibraryImportPreviewScreen(
//            downloadDocument: {
//                try await dropboxFileService.downloadFile(dropboxPath: dropboxPath)
//            }
//        )
//        .modelContainer(for: [MediaItem.self, Season.self, Episode.self])

        TabView {
//            Tab("Import Preview", systemImage: "square.and.arrow.down") {
//                VideoLibraryImportPreviewScreen(
//                    downloadDocument: {
//                        try await dropboxFileService.downloadFile(dropboxPath: dropboxPath)
//                    }
//                )
//                .modelContainer(for: [MediaItem.self, Season.self, Episode.self])
//            }
            Tab("Collection", systemImage: "film.stack") {
                LibraryListView()
            }

            Tab("Statistics", systemImage: "chart.bar") {
                StatisticsView()
            }
        }
        .alert(
            "Collection update",
            isPresented: Binding(
                get: { statusMessage != nil },
                set: { if !$0 { statusMessage = nil } }
            )
        ) {
            Button("OK") { statusMessage = nil }
        } message: {
            Text(statusMessage ?? "")
        }

        if let errorMessage {
            Text(errorMessage)
                .foregroundStyle(.red)
                .font(.footnote)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
}

#Preview {
    let authManager = DropboxAuthManager()

    MainView()
        .environment(DropboxFileService(authManager: authManager))
        .modelContainer(PreviewData.container)
}
