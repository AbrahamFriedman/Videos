//
//  ImportedPuzzles.swift
//  JigsawPuzzles
//
//  Created by Abraham Friedman on 11/13/26.
//

import Foundation
import SwiftData

struct ImportedVideo: Codable, Sendable {
    var title: String
    var pieceCount: Int
    var note: String?
    var completionDate: Date?
    var setPosition: Int?
    var setSize: Int?
    var copyCount: Int

    init(
        title: String,
        pieceCount: Int,
        note: String? = nil,
        completionDate: Date? = nil,
        setPosition: Int? = nil,
        setSize: Int? = nil,
        copyCount: Int = 1
    ) {
        self.title = title
        self.pieceCount = pieceCount
        self.note = note
        self.completionDate = completionDate
        self.setPosition = setPosition
        self.setSize = setSize
        self.copyCount = copyCount
    }
}
