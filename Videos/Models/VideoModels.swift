import Foundation
import SwiftData

// MARK: - Enums

enum MediaType: String, Codable, CaseIterable, Identifiable {
    case movie
    case tvShow
    
    var id: Self { self }
    
    var displayName: String {
        switch self {
        case .movie: "Movie"
        case .tvShow: "TV Show"
        }
    }
}

enum MediaFormat: String, Codable, CaseIterable, Identifiable, Comparable {
    case dvd
    case dvdr
    case bluRay
    case bluRay3D
    case uhdBluRay
    case video
    
    var id: Self { self }
    
    var displayName: String {
        switch self {
        case .dvd: "DVD"
        case .dvdr: "DVD-R"
        case .bluRay: "Blu-ray"
        case .bluRay3D: "Blu-Ray 3D"
        case .uhdBluRay: "4K UHD"
        case .video: "Video"
        }
    }
    
    static func < (lhs: MediaFormat, rhs: MediaFormat) -> Bool {
        let order: [MediaFormat] = [.dvd, .bluRay, .bluRay3D, .uhdBluRay, .dvdr, .video]
        return (order.firstIndex(of: lhs) ?? 0) < (order.firstIndex(of: rhs) ?? 0)
    }
}

// MARK: - MediaItem Model

@Model
final class MediaItem {
    var title: String
    var releaseYear: Int?
    var type: MediaType
    var formats: Set<MediaFormat> = []
    var discCount: Int?
    var isCompleteSeries: Bool = false
    var copies: Int
    var notes: String = ""
    
    @Relationship(deleteRule: .cascade, inverse: \Season.show)
    var seasons: [Season] = []
    var ownedSeasonNumbers: [Int] = []
    var missingSeasonNumbers: [Int] = []
    var missingSeasonCount: Int {
        missingSeasonNumbers.count
    }
    
    init(
        title: String,
        releaseYear: Int? = nil,
        type: MediaType,
        formats: Set<MediaFormat> = [],
        discCount: Int? = nil,
        isCompleteSeries: Bool = false,
        copies: Int = 1,
        notes: String = "",
        seasons: [Season] = [],
        ownedSeasonNumbers: [Int] = [],
        missingSeasonNumbers: [Int] = [],
    ) {
        self.title = title
        self.releaseYear = releaseYear
        self.type = type
        self.formats = formats
        self.discCount = discCount
        self.isCompleteSeries = isCompleteSeries
        self.copies = copies
        self.notes = notes
        self.seasons = seasons
        self.ownedSeasonNumbers = ownedSeasonNumbers
        self.missingSeasonNumbers = missingSeasonNumbers
    }
    
    // MARK: - Computed Helpers
    
    /// Sums all known season disc counts (omitting any nil/sealed seasons).
    /// Returns nil only if NO disc counts are known for the title.
    var totalDiscCount: Int? {
        switch type {
        case .movie:
            return discCount
        case .tvShow:
            guard !seasons.isEmpty else {
                return discCount
            }
            let knownSeasonDiscs = seasons.compactMap(\.knownDiscCount)
            guard !knownSeasonDiscs.isEmpty else {
                return nil
            }
            return knownSeasonDiscs.reduce(0, +)
        }
    }
    
    /// True if a TV show has at least one season with an unknown (nil) disc count
    var hasUnknownSeasonDiscs: Bool {
        type == .tvShow && seasons.contains { $0.knownDiscCount == nil }
    }
    
    /// Unique sorted formats across a movie or all seasons of a TV show
    var displayFormats: [MediaFormat] {
        var combined = formats
        if type == .tvShow {
            for season in seasons {
                combined.formUnion(season.formats)
            }
        }
        return combined.sorted()
    }
    
    /// Seasons sorted numerically (Season 1, Season 2, etc.)
    var sortedSeasons: [Season] {
        seasons.sorted { $0.seasonNumber < $1.seasonNumber }
    }
    
    var allKnownSeasonNumbers: [Int] {
        Array(Set(
            ownedSeasonNumbers + missingSeasonNumbers
        )).sorted()
    }
    
    /// Subtitle shown in the main list row
    var subtitle: String {
        let baseLabel: String = {
            switch type {
            case .movie:
                return "Movie"
            case .tvShow:
                let count = seasons.count
                if count == 0 {
                    return "TV Show"
                }
                return count == 1 ? "1 Season" : "\(count) Seasons"
            }
        }()
        
        if let discs = totalDiscCount {
            let plus = hasUnknownSeasonDiscs ? "+" : ""
            let discLabel = (discs == 1 && !hasUnknownSeasonDiscs) ? "1 Disc" : "\(discs)\(plus) Discs"
            return "\(baseLabel) • \(discLabel)"
        } else {
            return baseLabel
        }
    }
}

// MARK: - Season Model

@Model
final class Season { // Or BoxSet / MediaItem
    var seasonNumber: Int
    var formats: Set<MediaFormat> = []
    var knownDiscCount: Int?
    var isCompleteSeason: Bool = true
    var notes: String = ""
    var show: MediaItem?
    
    @Relationship(deleteRule: .cascade, inverse: \Episode.season)
    var episodes: [Episode] = []
    
    init(
        seasonNumber: Int,
        formats: Set<MediaFormat> = [],
        knownDiscCount: Int? = nil,
        notes: String = "",
        episodes: [Episode] = []
    ) {
        self.seasonNumber = seasonNumber
        self.formats = formats
        self.knownDiscCount = knownDiscCount
        self.notes = notes
        self.episodes = episodes
    }
    
    // MARK: - Computed Helpers
    
    var sortedEpisodes: [Episode] {
        episodes.sorted { $0.episodeNumber < $1.episodeNumber }
    }

    var displayName: String {
        "Season \(seasonNumber)"
    }
    
    func updateCompleteness() {
        isCompleteSeason = !episodes.contains { $0.missing }
    }
}

// MARK: - Episode Model

@Model
final class Episode {
    var episodeNumber: Int
    var title: String
    var missing: Bool
    
    var season: Season?

    init(episodeNumber: Int, title: String, missing: Bool) {
        self.episodeNumber = episodeNumber
        self.title = title
        self.missing = missing
    }
    
    var displayName: String {
        "Episode \(episodeNumber)"
    }
}
