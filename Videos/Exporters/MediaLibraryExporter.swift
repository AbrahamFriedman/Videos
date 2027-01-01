//
//  MediaLibraryExporter.swift
//  Videos
//
//  Created by Abraham Friedman on 12/21/26.
//


import Foundation
import SwiftData
import SwiftUI
import DropboxKit

@MainActor
struct MediaLibraryExporter {
    static func exportLibrary(
        from modelContext: ModelContext,
        dropboxFileService: DropboxFileService,
        dropboxPath: String
    ) async throws {
        // Fetch all media items.
        let descriptor = FetchDescriptor<MediaItem>()

        let items = try modelContext.fetch(descriptor)

        // Convert SwiftData models into export structures.
        let exportedItems = items
            .sorted {
                if $0.type != $1.type {
                    return $0.type.rawValue < $1.type.rawValue
                }
                return $0.title.localizedCaseInsensitiveCompare($1.title)
                    == .orderedAscending
            }
            .map { MediaItemExport(from: $0) }

        let export = MediaLibraryExport(
            mediaItems: exportedItems
        )

        // Encode as human-readable JSON.
        let encoder = JSONEncoder()
        encoder.outputFormatting = [
            .prettyPrinted,
            .withoutEscapingSlashes
        ]
        encoder.dateEncodingStrategy = .iso8601

        let jsonData = try encoder.encode(export)

        // Add a trailing newline for readability in text editors.
        var uploadData = jsonData
        uploadData.append(0x0A)

        // Upload the JSON file to Dropbox.
        try await dropboxFileService.uploadFile(
            data: uploadData,
            dropboxPath: dropboxPath
        )

        print("""
        Media library exported successfully.
        Items exported: \(exportedItems.count)
        Dropbox path: \(dropboxPath)
        """)
    }
}
