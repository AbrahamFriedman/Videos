//
//  MediaLibraryExport.swift
//  Videos
//
//  Created by Abraham Friedman on 12/21/26.
//


import Foundation

// MARK: - Export Document

struct MediaLibraryExport: Codable {
    let schemaVersion: Int
    let exportedAt: Date
    let mediaItems: [MediaItemExport]

    init(mediaItems: [MediaItemExport]) {
        self.schemaVersion = 1
        self.exportedAt = Date()
        self.mediaItems = mediaItems
    }
}

// MARK: - Media Item

struct MediaItemExport: Codable {
    let title: String
    let releaseYear: Int?
    let type: MediaType
    let formats: [MediaFormat]
    let discCount: Int?
    let isCompleteSeries: Bool
    let copies: Int
    let notes: String

    let ownedSeasonNumbers: [Int]
    let missingSeasonNumbers: [Int]

    let seasons: [SeasonExport]

    init(from item: MediaItem) {
        title = item.title
        releaseYear = item.releaseYear
        type = item.type
        formats = item.formats.sorted()
        discCount = item.discCount
        isCompleteSeries = item.isCompleteSeries
        copies = item.copies
        notes = item.notes

        ownedSeasonNumbers = item.ownedSeasonNumbers.sorted()
        missingSeasonNumbers = item.missingSeasonNumbers.sorted()

        seasons = item.seasons
            .sorted { $0.seasonNumber < $1.seasonNumber }
            .map { SeasonExport(from: $0) }
    }
}

// MARK: - Season

struct SeasonExport: Codable {
    let seasonNumber: Int
    let formats: [MediaFormat]
    let knownDiscCount: Int?
    let notes: String
    let episodes: [EpisodeExport]

    init(from season: Season) {
        seasonNumber = season.seasonNumber
        formats = season.formats.sorted()
        knownDiscCount = season.knownDiscCount
        notes = season.notes

        episodes = season.episodes
            .sorted { $0.episodeNumber < $1.episodeNumber }
            .map { EpisodeExport(from: $0) }
    }
}

// MARK: - Episode

struct EpisodeExport: Codable {
    let episodeNumber: Int
    let title: String
    let missing: Bool

    init(from episode: Episode) {
        episodeNumber = episode.episodeNumber
        title = episode.title
        missing = episode.missing
    }
}
