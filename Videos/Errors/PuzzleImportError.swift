//
//  VideoError.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import Foundation

enum VideoImportError: LocalizedError {
    case unsupportedDocument
    case missingDocumentXML
    case invalidJSON

    var errorDescription: String? {
        switch self {
        case .unsupportedDocument: "The Word document is not a supported OOXML ZIP file."
        case .missingDocumentXML: "The Word document has no word/document.xml part."
        case .invalidJSON: "The JSON file does not contain any records."
        }
    }
}
