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

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case exportedAt
        case mediaItems
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(exportedAt, forKey: .exportedAt)
        try container.encode(mediaItems, forKey: .mediaItems)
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
    let seasons: [SeasonExport]
    let ownedSeasonNumbers: [Int]
    let missingSeasonNumbers: [Int]

    init(from item: MediaItem) {
        title = item.title
        releaseYear = item.releaseYear
        type = item.type
        formats = item.formats.sorted()
        discCount = item.discCount
        isCompleteSeries = item.isCompleteSeries
        copies = item.copies
        notes = item.notes

        seasons = item.seasons
            .sorted { $0.seasonNumber < $1.seasonNumber }
            .map { SeasonExport(from: $0) }

        ownedSeasonNumbers = item.ownedSeasonNumbers.sorted()
        missingSeasonNumbers = item.missingSeasonNumbers.sorted()
    }

    private enum CodingKeys: String, CodingKey {
        case title
        case releaseYear
        case type
        case formats
        case discCount
        case isCompleteSeries
        case copies
        case notes
        case seasons
        case ownedSeasonNumbers
        case missingSeasonNumbers
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(releaseYear, forKey: .releaseYear)
        try container.encode(type, forKey: .type)
        try container.encode(formats, forKey: .formats)
        try container.encodeIfPresent(discCount, forKey: .discCount)
        try container.encode(isCompleteSeries, forKey: .isCompleteSeries)
        try container.encode(copies, forKey: .copies)
        try container.encode(notes, forKey: .notes)
        try container.encode(seasons, forKey: .seasons)
        try container.encode(ownedSeasonNumbers, forKey: .ownedSeasonNumbers)
        try container.encode(missingSeasonNumbers, forKey: .missingSeasonNumbers)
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

    private enum CodingKeys: String, CodingKey {
        case seasonNumber
        case formats
        case knownDiscCount
        case notes
        case episodes
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(seasonNumber, forKey: .seasonNumber)
        try container.encode(formats, forKey: .formats)
        try container.encodeIfPresent(knownDiscCount, forKey: .knownDiscCount)
        try container.encode(notes, forKey: .notes)
        try container.encode(episodes, forKey: .episodes)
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

    private enum CodingKeys: String, CodingKey {
        case episodeNumber
        case title
        case missing
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(episodeNumber, forKey: .episodeNumber)
        try container.encode(title, forKey: .title)
        try container.encode(missing, forKey: .missing)
    }
}
