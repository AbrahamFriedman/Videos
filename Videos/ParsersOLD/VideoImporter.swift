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
