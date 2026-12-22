//
//  JSONParser.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import Foundation

class JSONParser {
    func parseJSON(data: Data) throws -> [ImportedVideo] {
        if let videos = try? JSONDecoder().decode([ImportedVideo].self, from: data) {
            return videos
        }
        struct Collection: Decodable { let videos: [ImportedVideo] }
        if let collection = try? JSONDecoder().decode(Collection.self, from: data) {
            return collection.videos
        }
        throw VideoImportError.invalidJSON
    }
}
