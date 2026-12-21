//
//  VideoImporter.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import Foundation

/// Read the file and get the data in XML format. Parse the XML to return a list of videos.
struct VideoImporter {
    func parse(data: Data) throws -> [ImportedVideo] {
        let xml = try OOXMLReader.documentXML(from: data)
        return WordDocumentParser().parse(xml: xml)
    }
}

struct MediaLibraryImporter {
    func importLibrary(jsonData: Data) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let library = try decoder.decode(
            MediaLibraryExport.self,
            from: jsonData
        )

        print("Schema version: \(library.schemaVersion)")
        print("Number of titles: \(library.mediaItems.count)")
    }
}
