//
//  PreviewData.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import Foundation
import SwiftData

enum PreviewData {
    // MARK - Movies
    
    static let video1 = MediaItem(title: "Peppermint", type: .movie, discCount: 1, copies: 2)
    static let video2 = MediaItem(title: "Two Night Stand", type: .movie, discCount: 1)
    static let video3 = MediaItem(title: "Minions", type: MediaType.movie, formats: [.dvd, .bluRay], discCount: 2)
    
    // MARK - TV Shows
    
    static let show1 = MediaItem(
        title: "Happy Endings",
        releaseYear: 1998,
        type: .tvShow,
        discCount: 7,
        notes: "I haven't watched this yet",
        seasons: [
            Season(seasonNumber: 1, formats: [.bluRay], knownDiscCount: 3),
            Season(seasonNumber: 3, formats: [.dvd], knownDiscCount: 3),
            Season(seasonNumber: 5, knownDiscCount: 1)
        ]
    )
    
    static let show2 = MediaItem(
        title: "King of Thrones",
        releaseYear: 2011,
        type: .tvShow,
        formats: [.dvd, .bluRay],
        discCount: 12,
        isCompleteSeries: true,
        notes: "Waiting for next season",
        seasons: [
            Season(seasonNumber: 1, knownDiscCount: 3),
            Season(seasonNumber: 2, knownDiscCount: 3),
            Season(seasonNumber: 3, knownDiscCount: 6)
        ]
    )
    
    // MARK - Box Sets
    
    static let box1 = MediaItem(
        title: "Full Metal Panic!",
        type: .tvShow,
        discCount: 7,
        seasons: [
            Season(
                seasonNumber: 1,
                formats: [.dvd],
                knownDiscCount: 1,
                notes: "",
            )
        ]
    )
    
    
    
    
    // MARK - Container

    static let container: ModelContainer = {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: MediaItem.self, configurations: configuration)

        let context = container.mainContext

        // Add videos
        container.mainContext.insert(video1)
        container.mainContext.insert(video2)
        container.mainContext.insert(video3)
        container.mainContext.insert(show1)
        container.mainContext.insert(show2)
        container.mainContext.insert(box1)

        return container
    }()
}
