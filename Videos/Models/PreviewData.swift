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
    
    static let movie1 = MediaItem(title: "Peppermint", type: .movie, discCount: 1, copies: 2)
    static let movie2 = MediaItem(title: "Two Night Stand", type: .movie, discCount: 1)
    static let movie3 = MediaItem(title: "Minions", type: MediaType.movie, formats: [.dvd, .bluRay, .dvdr, .bluRay3D, .uhdBluRay, .video], discCount: 2, copies: 2)
    static let movie4 = MediaItem(title: "G Gundam Mobile Fighter Express Special Version", type: .movie, discCount: 1)
    
    // MARK - TV Shows
    
    static let tvShow1 = MediaItem(
        title: "Happy Endings",
        releaseYear: 1998,
        type: .tvShow,
        formats: [.dvd, .bluRay],
        discCount: 7,
        notes: "I haven't watched this yet",
        seasons: [
            Season(seasonNumber: 1, formats: [.bluRay], knownDiscCount: 3),
            Season(seasonNumber: 3, formats: [.dvd], knownDiscCount: 3),
            Season(seasonNumber: 5, knownDiscCount: 1),
        ]
    )
    
    static let tvShow2 = MediaItem(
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
            Season(seasonNumber: 3, knownDiscCount: 6),
        ],
        ownedSeasonNumbers: [1, 2, 3],
        missingSeasonNumbers: [],
    )
    
    static let tvShow3 = MediaItem(
        title: "100, The",
        releaseYear: 2020,
        type: .tvShow,
        formats: [.dvd, .bluRay],
        discCount: 9,
        isCompleteSeries: false,
        seasons: [
            Season(seasonNumber: 1, knownDiscCount: 3),
            Season(seasonNumber: 2, knownDiscCount: 3),
            Season(seasonNumber: 3, knownDiscCount: 3),
        ],
        ownedSeasonNumbers: [1, 2, 3],
        missingSeasonNumbers: [4, 5],
    )
    
    static let tvShow4 = MediaItem(
        title: "3rd Rock From the Sun",
        type: .tvShow,
        formats: [.dvd],
        isCompleteSeries: false,
        seasons: [
            Season(seasonNumber: 1, formats: [.dvd], knownDiscCount: 2),
            Season(seasonNumber: 2, formats: [.dvd], knownDiscCount: 4),
            Season(seasonNumber: 3, formats: [.dvd], knownDiscCount: 5),
            Season(seasonNumber: 4, formats: [.dvd], knownDiscCount: 3),
            Season(seasonNumber: 5, formats: [.dvd], knownDiscCount: 4),
        ],
        ownedSeasonNumbers: [1, 2, 3, 4, 5],
        missingSeasonNumbers: [6],
    )
    
    // MARK - Box Sets
    
    static let box1 = MediaItem(
        title: "Full Metal Panic!",
        type: .tvShow,
        discCount: 7,
        isCompleteSeries: true,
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
        container.mainContext.insert(movie1)
        container.mainContext.insert(movie2)
        container.mainContext.insert(movie3)
        container.mainContext.insert(movie4)
        container.mainContext.insert(tvShow1)
        container.mainContext.insert(tvShow2)
        container.mainContext.insert(tvShow4)
        container.mainContext.insert(tvShow3)
        container.mainContext.insert(box1)

        return container
    }()
}
