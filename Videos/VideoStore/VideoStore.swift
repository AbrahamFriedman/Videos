//
//  VideoStore.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import Foundation
import SwiftData
import SwiftUI
import DropboxKit

@MainActor
final class VideoStore {
    @DropboxRevision private var savedRevision
    
    func revisionToImport(dropboxFileService: DropboxFileService, dropboxPath: String) async throws -> String? {
        let metadata = try await dropboxFileService.getFileMetadata(dropboxPath: dropboxPath)

        print("Checking file rev metadata \(metadata.rev) vs. savedRevision \(savedRevision)")

        guard metadata.rev != savedRevision else {
            print("File is already up to date (rev: \(metadata.rev))")
            return nil
        }

        return metadata.rev
    }

    func isNewFile(dropboxFileService: DropboxFileService, dropboxPath: String, in modelContext: ModelContext) async throws -> Bool {
        let metadata = try await dropboxFileService.getFileMetadata(dropboxPath: dropboxPath)

        // Skip download if the file version on Dropbox hasn't changed
        print("Checking file rev metadata \(metadata.rev) vs. savedRevision \(savedRevision)")
        guard metadata.rev != savedRevision else {
            print("File is already up to date (rev: \(metadata.rev))")
            return false
        }
        
        return true
    }
    
    func getFileRevision(dropboxFileService: DropboxFileService, dropboxPath: String, in modelContext: ModelContext) async throws -> String {
        let metadata = try await dropboxFileService.getFileMetadata(dropboxPath: dropboxPath)
        
        return metadata.rev
    }
    
    func deleteCollection(in modelContext: ModelContext) throws {
        try modelContext.delete(model: MediaItem.self)
        try modelContext.save()
    }
    
    func syncVideoData(dropboxFileService: DropboxFileService, dropboxPath: String, in modelContext: ModelContext)
        async -> String
    {
        do {
            let metadata = try await dropboxFileService.getFileMetadata(dropboxPath: dropboxPath)

            // Skip download if the file version on Dropbox hasn't changed
            guard metadata.rev != savedRevision else {
                print("File is already up to date (rev: \(metadata.rev))")
                return "File is already up to date."
            }

            // Download only when a newer revision is detected
            let fileData = try await dropboxFileService.downloadFile(dropboxPath: dropboxPath)
            let imported = try VideoImporter().parse(data: fileData)

            guard !imported.isEmpty else {
                print("The file contained no video records.")
                return "The file contained no video records."
            }

            try VideoStore().replaceCollection(
                with: imported,
                in: modelContext
            )

            // Save videos to SwiftData, then record the new revision
            savedRevision = metadata.rev

            print("Updated \(imported.count) videos from Dropbox.")
            return "Updated \(imported.count) videos from Dropbox."
        } catch {
            print("\(error.localizedDescription)")
            return "\(error.localizedDescription)"
        }
    }

    func replaceCollection(
        with imported: [ImportedVideo],
        in context: ModelContext
    ) throws {
//        let existing = try context.fetch(FetchDescriptor<PuzzleCompany>())
//        existing.forEach(context.delete)
//
//        let grouped = Dictionary(grouping: imported, by: \.company)
//        for (name, puzzles) in grouped {
//            let company = PuzzleCompany(name: name)
//            context.insert(company)
//            for item in puzzles {
//                context.insert(
//                    MediaItem(
//                        title: item.title,
//                        pieceCount: item.pieceCount,
//                        note: item.note,
//                        completionDate: item.completionDate,
//                        setPosition: item.setPosition,
//                        setSize: item.setSize,
//                        copyCount: item.copyCount,
//                        company: company
//                    )
//                )
//            }
//        }
//        try context.save()
    }
}
