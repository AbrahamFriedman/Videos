//
//  LibraryExport.swift
//  Videos
//
//  Created by Abraham Friedman on 12/21/26.
//

import SwiftUI
import SwiftData
import DropboxKit

struct LibraryExport: View {
    var body: some View {
        Text(/*@START_MENU_TOKEN@*/"Hello, World!"/*@END_MENU_TOKEN@*/)
    }
    
    @Environment(\.modelContext) private var modelContext
    @Environment(DropboxFileService.self) private var dropboxFileService

    private func exportLibrary() {
        Task {
            do {
                try await MediaLibraryExporter.exportLibrary(
                    from: modelContext,
                    dropboxFileService: dropboxFileService,
                    dropboxPath: "/Videos/VideoLibrary.json"
                )

                print("Export completed.")
            } catch {
                print("Export failed: \(error.localizedDescription)")
            }
        }
    }
}

#Preview {
    LibraryExport()
}
