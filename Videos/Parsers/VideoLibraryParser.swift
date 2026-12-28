import Foundation
import SwiftData
import ZIPFoundation

// MARK: - DOCX input model

public struct DOCXParagraph: Sendable {
    public let text: String
    public let isBold: Bool
    public let isUnderlined: Bool
    public let leftIndentTwips: Int?

    public init(
        text: String,
        isBold: Bool = false,
        isUnderlined: Bool = false,
        leftIndentTwips: Int? = nil
    ) {
        self.text = text
        self.isBold = isBold
        self.isUnderlined = isUnderlined
        self.leftIndentTwips = leftIndentTwips
    }
}

/// Reads paragraph text and the title formatting used by the source document.
/// Add ZIPFoundation to the iOS target with Swift Package Manager.
public enum DOCXReader {
    /// Reads a DOCX directly from bytes returned by Dropbox or another data source.
    public static func paragraphs(from docxData: Data) throws -> [DOCXParagraph] {
        let archive = try Archive(data: docxData, accessMode: .read)
        guard let entry = archive["word/document.xml"] else {
            throw DOCXReadError.missingDocumentXML
        }
        var xmlData = Data()
        _ = try archive.extract(entry) { xmlData.append($0) }
        let parser = XMLParser(data: xmlData)
        let delegate = WordDocumentDelegate()
        parser.delegate = delegate
        guard parser.parse() else {
            throw parser.parserError ?? DOCXReadError.invalidXML
        }
        return delegate.paragraphs
    }

    /// Retained for callers that already have a local DOCX URL.
    public static func paragraphs(from url: URL) throws -> [DOCXParagraph] {
        try paragraphs(from: Data(contentsOf: url))
    }
}

public enum DOCXReadError: Error, LocalizedError {
    case missingDocumentXML
    case invalidXML
    public var errorDescription: String? {
        switch self {
        case .missingDocumentXML: return "The DOCX archive does not contain word/document.xml."
        case .invalidXML: return "The DOCX document XML could not be parsed."
        }
    }
}

private final class WordDocumentDelegate: NSObject, XMLParserDelegate {
    private(set) var paragraphs: [DOCXParagraph] = []
    private var inParagraph = false
    private var inText = false
    private var text = ""
    private var paragraphBold = false
    private var paragraphUnderline = false
    private var paragraphIndent: Int?
    private var currentRunBold = false
    private var currentRunUnderline = false

    func parser(
        _ parser: XMLParser,
        didStartElement name: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        switch name {
        case "w:p":
            inParagraph = true
            text = ""
            paragraphBold = false
            paragraphUnderline = false
            paragraphIndent = nil
        case "w:r":
            currentRunBold = false
            currentRunUnderline = false
        case "w:b":
            currentRunBold = attributeDict["w:val"] != "0" && attributeDict["w:val"] != "false"
        case "w:u":
            currentRunUnderline = attributeDict["w:val"] != "none"
        case "w:ind":
            if let raw = attributeDict["w:left"] ?? attributeDict["w:start"], let n = Int(raw) {
                paragraphIndent = n
            }
        case "w:t": inText = true
        case "w:tab": if inParagraph { text += "\t" }
        case "w:br", "w:cr": if inParagraph { text += "\n" }
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard inParagraph, inText else { return }
        text += string
        if currentRunBold { paragraphBold = true }
        if currentRunUnderline { paragraphUnderline = true }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName qName: String?) {
        switch name {
        case "w:t": inText = false
        case "w:p":
            let value = text.replacingOccurrences(of: "\u{00A0}", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty {
                paragraphs.append(
                    DOCXParagraph(
                        text: value,
                        isBold: paragraphBold,
                        isUnderlined: paragraphUnderline,
                        leftIndentTwips: paragraphIndent
                    )
                )
            }
            inParagraph = false
        default: break
        }
    }
}

// MARK: - Parsed representation

public enum ParsedVideoFormat: String, CaseIterable, Sendable {
    case dvd, dvdR, bluRay, bluRay3D, uhdBluRay, video
}

public struct ParsedEpisode: Sendable {
    public var episodeNumber: Int
    public var title: String
    public var missing: Bool
    public var sourceLine: String
}

public struct ParsedSeason: Sendable {
    public var number: Int

    /// Disc count assigned specifically to this season.
    public var knownDiscCount: Int?

    public var formats: Set<ParsedVideoFormat>
    public var notes: [String]

    /// True when a season heading exists in the source.
    public var isOwned: Bool

    /// All episodes listed for this season.
    public var episodes: [ParsedEpisode]
}

public struct ParsedVideoItem: Sendable {
    public var title: String
    public var type: MediaKind
    public var formats: Set<ParsedVideoFormat>
    public var discCount: Int?
    public var copies: Int
    public var isCompleteSeries: Bool
    public var missingSeasonNumbers: [Int]
    public var seasons: [ParsedSeason]
    public var notes: [String]
    public var sourceLines: [String]
}

public enum MediaKind: Sendable, Equatable { case movie, tvShow }

public struct MissingSeasonRecord: Sendable {
    public var showTitle: String
    public var seasonNumbers: [Int]
    public var note: String?
    public var sourceLine: String
}

public struct VideoParseIssue: Sendable {
    public enum Severity: Sendable { case warning, error }
    public var severity: Severity
    public var message: String
    public var sourceLine: String
}

public struct VideoLibraryParseResult: Sendable {
    public var items: [ParsedVideoItem]
    public var missingSeasons: [MissingSeasonRecord]
    public var issues: [VideoParseIssue]
    public var ignoredParagraphs: [String]
}

// MARK: - Parser

public struct VideoLibraryParser {
    public init() {}

    public func parse(_ paragraphs: [DOCXParagraph]) -> VideoLibraryParseResult {
        var result = VideoLibraryParseResult(items: [], missingSeasons: [], issues: [], ignoredParagraphs: [])
        let cleaned = paragraphs.map { $0.text.replacingOccurrences(of: "\t", with: "    ") }
        guard let missingIndex = cleaned.firstIndex(where: { $0.caseInsensitiveCompare("MISSING") == .orderedSame }),
            let dvdIndex = cleaned.firstIndex(where: { $0.caseInsensitiveCompare("DVD") == .orderedSame }),
            dvdIndex > missingIndex
        else {
            result.issues.append(
                .init(severity: .error, message: "Could not find the MISSING and DVD section headings.", sourceLine: "")
            )
            return result
        }

        for line in cleaned[(missingIndex + 1)..<dvdIndex] {
            if let record = parseMissingLine(line) {
                result.missingSeasons.append(record)
            } else if !line.trimmingCharacters(in: .whitespaces).isEmpty {
                result.issues.append(
                    .init(severity: .warning, message: "Could not interpret this MISSING entry.", sourceLine: line)
                )
            }
        }

        let dvdParagraphs = Array(paragraphs[(dvdIndex + 1)...])
        let dvdLines = Array(cleaned[(dvdIndex + 1)...])
        var index = 0
        while index < dvdLines.count {
            let line = dvdLines[index].trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty {
                index += 1
                continue
            }

            // Word sometimes stores a wrapped title as a separate paragraph. Join only
            // obvious continuation paragraphs; do not merge ordinary next-title entries.
            var logical = line
            var source = [line]
            while logical.hasSuffix("/") || logical.hasSuffix("-") || logical.hasSuffix("(") {
                let next = index + 1
                guard next < dvdLines.count else { break }
                let continuation = dvdLines[next].trimmingCharacters(in: .whitespacesAndNewlines)
                guard !continuation.isEmpty else { break }
                logical += continuation
                source.append(continuation)
                index += 1
            }

            if let episodeItem = parseEpisodeEntry(logical, sourceLines: source) {
                result.items.append(episodeItem)

            } else if let item = parseDVDEntry(logical, sourceLines: source) {
                result.items.append(item)

            } else {
                result.ignoredParagraphs.append(logical)
                result.issues.append(
                    .init(
                        severity: .warning,
                        message: "Entry retained as unparsed text.",
                        sourceLine: logical
                    )
                )
            }
            index += 1
        }

        // A TV show may occupy many source lines (one line per season). Collapse
        // those lines into one ParsedVideoItem before importing into SwiftData.
        result.items = mergeTVShowEntries(result.items)

        // Attach season gaps from the MISSING section to the single matching show.
        for record in result.missingSeasons {
            if let itemIndex = result.items.firstIndex(where: {
                $0.type == .tvShow
                    && $0.title.compare(record.showTitle, options: [.caseInsensitive, .diacriticInsensitive])
                        == .orderedSame
            }) {
                result.items[itemIndex].missingSeasonNumbers = Array(
                    Set(
                        result.items[itemIndex].missingSeasonNumbers + record.seasonNumbers
                    )
                ).sorted()
            }
        }

        // Seasons without an ownership heading are missing seasons
        // when they contain episode information.

        for itemIndex in result.items.indices {

            let inferredMissingSeasons = result.items[itemIndex].seasons
                .filter { !$0.isOwned && !$0.episodes.isEmpty }
                .map(\.number)

            result.items[itemIndex].missingSeasonNumbers = Array(
                Set(
                    result.items[itemIndex].missingSeasonNumbers + inferredMissingSeasons
                )
            ).sorted()
        }

        // Determine series completeness after all missing seasons have been identified.
        for itemIndex in result.items.indices where result.items[itemIndex].type == .tvShow {
            result.items[itemIndex].isCompleteSeries =
                result.items[itemIndex].missingSeasonNumbers.isEmpty
        }

        _ = dvdParagraphs  // Retain the formatting-aware paragraph stream for future title-heading rules.
        return result
    }

    private func mergeTVShowEntries(_ sourceItems: [ParsedVideoItem]) -> [ParsedVideoItem] {
        var merged: [ParsedVideoItem] = []
        var showIndexByKey: [String: Int] = [:]

        for incoming in sourceItems {
            guard incoming.type == .tvShow else {
                merged.append(incoming)
                continue
            }

            let key = incoming.title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard let existingIndex = showIndexByKey[key] else {
                showIndexByKey[key] = merged.count
                merged.append(incoming)
                continue
            }

            var existing = merged[existingIndex]
            existing.formats.formUnion(incoming.formats)
            existing.isCompleteSeries = existing.isCompleteSeries || incoming.isCompleteSeries
            existing.copies = max(existing.copies, incoming.copies)
            existing.missingSeasonNumbers = Array(Set(existing.missingSeasonNumbers + incoming.missingSeasonNumbers))
                .sorted()
            existing.notes = Array(Set(existing.notes + incoming.notes)).sorted()
            existing.sourceLines.append(contentsOf: incoming.sourceLines)

            // Disc totals on the parent are retained only for entries that describe a
            // multi-season/group package. Individual season disc counts live on Season.
            if let incomingGroupDiscCount = incoming.discCount {
                existing.discCount = (existing.discCount ?? 0) + incomingGroupDiscCount
            }

            for incomingSeason in incoming.seasons {
                if let seasonIndex = existing.seasons.firstIndex(
                    where: { $0.number == incomingSeason.number }
                ) {
                    existing.seasons[seasonIndex].formats.formUnion(
                        incomingSeason.formats
                    )

                    if existing.seasons[seasonIndex].knownDiscCount == nil {
                        existing.seasons[seasonIndex].knownDiscCount =
                            incomingSeason.knownDiscCount
                    }

                    existing.seasons[seasonIndex].notes = Array(
                        Set(
                            existing.seasons[seasonIndex].notes + incomingSeason.notes
                        )
                    ).sorted()

                    // A season heading establishes ownership.
                    existing.seasons[seasonIndex].isOwned =
                        existing.seasons[seasonIndex].isOwned || incomingSeason.isOwned

                    // Merge episodes without duplicating episode numbers.
                    for incomingEpisode in incomingSeason.episodes {

                        if let episodeIndex = existing.seasons[seasonIndex]
                            .episodes.firstIndex(where: {
                                $0.episodeNumber == incomingEpisode.episodeNumber
                            })
                        {

                            let existingEpisode =
                                existing.seasons[seasonIndex].episodes[episodeIndex]

                            existing.seasons[seasonIndex].episodes[episodeIndex] =
                                ParsedEpisode(
                                    episodeNumber: incomingEpisode.episodeNumber,
                                    title: incomingEpisode.title.isEmpty
                                        ? existingEpisode.title
                                        : incomingEpisode.title,
                                    missing: existingEpisode.missing || incomingEpisode.missing,
                                    sourceLine: incomingEpisode.sourceLine
                                )

                        } else {
                            existing.seasons[seasonIndex].episodes.append(
                                incomingEpisode
                            )
                        }
                    }

                    existing.seasons[seasonIndex].episodes.sort {
                        $0.episodeNumber < $1.episodeNumber
                    }

                } else {
                    existing.seasons.append(incomingSeason)
                }
            }
            existing.seasons.sort { $0.number < $1.number }
            merged[existingIndex] = existing
        }
        return merged
    }

    private func parseMissingLine(_ raw: String) -> MissingSeasonRecord? {
        let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let pattern =
            #"^(.*?)\s+((?:\d+\s*(?:--?|–)\s*\d+|\d+)(?:\s*,\s*(?:\d+\s*(?:--?|–)\s*\d+|\d+))*)(?:\s*\+)?(?:\s*[-,]?\s*(Part\s+\d+))?$"#
        guard let groups = captureGroups(pattern, in: line), groups.count > 2,
            let title = groups[1], let numberText = groups[2]
        else { return nil }
        let numbers = expandNumberList(numberText)
        guard !title.isEmpty, !numbers.isEmpty else { return nil }
        return MissingSeasonRecord(
            showTitle: title.trimmingCharacters(in: .whitespaces),
            seasonNumbers: numbers,
            note: groups.count > 3 ? groups[3] : nil,
            sourceLine: line
        )
    }

    private func parseEpisodeEntry(_ raw: String, sourceLines: [String]) -> ParsedVideoItem? {

        let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        // Detect and remove the optional (MISSING) marker first.
        let missingPattern = #"\s*\(\s*MISSING\s*\)\s*$"#

        let missingRange = line.range(
            of: missingPattern,
            options: [.regularExpression, .caseInsensitive]
        )

        let missing = missingRange != nil

        var episodeLine = line

        if let missingRange {
            episodeLine.removeSubrange(missingRange)
            episodeLine = episodeLine.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        }

        // Parse the remaining episode entry.
        let pattern = #"(?i)^(.+?)\s+[-–—]\s+Season\s+(\d+)\s+[-–—]\s+Episode\s+(\d+)\s*:\s*(.*?)$"#

        guard let groups = captureGroups(pattern, in: episodeLine),
            groups.count > 4,
            let showTitle = groups[1],
            let seasonText = groups[2],
            let episodeText = groups[3],
            let episodeTitle = groups[4],
            let seasonNumber = Int(seasonText),
            let episodeNumber = Int(episodeText)
        else {
            return nil
        }

        let episode = ParsedEpisode(
            episodeNumber: episodeNumber,
            title: episodeTitle.trimmingCharacters(in: .whitespaces),
            missing: missing,
            sourceLine: line
        )

        let season = ParsedSeason(
            number: seasonNumber,
            knownDiscCount: nil,
            formats: [],
            notes: [],
            isOwned: false,
            episodes: [episode]
        )

        return ParsedVideoItem(
            title: showTitle.trimmingCharacters(in: .whitespaces),
            type: .tvShow,
            formats: [],
            discCount: nil,
            copies: 1,
            isCompleteSeries: false,
            missingSeasonNumbers: [],
            seasons: [season],
            notes: [],
            sourceLines: sourceLines
        )
    }
    private func parseDVDEntry(_ raw: String, sourceLines: [String]) -> ParsedVideoItem? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        // Remove a final copies marker such as (2), but leave all other parentheticals intact.
        var copies = 1
        if let match = firstMatchRange(#"\((\d+)\)\s*$"#, in: text),
            match.groups.count > 1, let rawCount = match.groups[1], let count = Int(rawCount)
        {
            copies = max(1, count)
            text.removeSubrange(match.range)
            text = text.trimmingCharacters(in: .whitespaces)
        }

        let formats = detectFormats(text)
        let discCount = parseDiscCount(text)
        let complete = text.range(of: #"(?i)complete\s+series\b"#, options: .regularExpression) != nil
        let seasonMatches = extractSeasonNumbers(text)
        let hasEpisodeRange = text.range(of: #"(?i)Eps?\.\s*\d+"#, options: .regularExpression) != nil
        let isTV =
            complete || !seasonMatches.isEmpty || hasEpisodeRange
            || text.range(of: #"(?i)\b(?:series|season|seasons)\b"#, options: .regularExpression) != nil

        let title = normalizedBaseTitle(text)
        guard !title.isEmpty else { return nil }

        var seasons: [ParsedSeason] = []

        for number in seasonMatches {
            seasons.append(
                ParsedSeason(
                    number: number,
                    knownDiscCount: seasonMatches.count == 1 ? discCount : nil,
                    formats: formats,
                    notes: [],
                    isOwned: true,
                    episodes: []
                )
            )
        }

        var notes: [String] = []
        if text.range(of: #"(?i)\bsee\b"#, options: .regularExpression) != nil {
            notes.append("Cross-reference: \(text)")
        }
        if text.range(of: #"(?i)\bmissing\b"#, options: .regularExpression) != nil { notes.append(text) }
        if formats.contains(.video) { notes.append("Video format as recorded in source") }
        if discCount == nil && text.range(of: #"(?i)\?\s*(?:DVD|Blu-Ray)"#, options: .regularExpression) != nil {
            notes.append("Disc count unknown")
        }
        if text.range(of: #"(?i)\b(?:Eps?\.|Volume|Vol\.|Part|Disc|Set|Collection)\b"#, options: .regularExpression)
            != nil
            || (seasonMatches.isEmpty && text.range(of: #"(?i)\bSeasons?\b"#, options: .regularExpression) != nil)
        {
            notes.append(text)
        }

        let itemDiscCount = (isTV && seasonMatches.count == 1) ? nil : discCount
        return ParsedVideoItem(
            title: title,
            type: isTV ? .tvShow : .movie,
            formats: formats,
            discCount: itemDiscCount,
            copies: copies,
            isCompleteSeries: complete,
            missingSeasonNumbers: [],
            seasons: seasons,
            notes: Array(Set(notes)).sorted(),
            sourceLines: sourceLines
        )
    }

    private func normalizedBaseTitle(_ value: String) -> String {
        var title = value

        // Remove trailing metadata parentheticals only when they clearly describe media,
        // disc quantity, episode ranges, or missing status. Keep descriptive title text.
        let patterns = [
            #"\s*\((?:\?\s*)?(?:\d+\s*)?(?:DVDs?|Blu-?Rays?|DVD-R|video|R2)(?:[^)]*)\)"#,
            #"\s*\(\s*see\s+[^)]*\)"#,
            #"\s*\(\s*MISSING[^)]*\)"#,
            #"\s*\(\s*Eps?\.[^)]*\)"#,
        ]

        for pattern in patterns {
            title = title.replacingOccurrences(
                of: pattern,
                with: "",
                options: [.regularExpression, .caseInsensitive]
            )
        }

        // Accept regular hyphens, en dashes, and em dashes.
        title = title.replacingOccurrences(
            of: #"\s+[-–—]\s+(?:1st|2nd|3rd|\d+(?:\.\d+)?(?:st|nd|rd|th)?)\s+Season\b.*$"#,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )

        title = title.replacingOccurrences(
            of: #"\s+[-–—]\s+Seasons?\s+\d+.*$"#,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )

        title = title.replacingOccurrences(
            of: #"\s+[-–—]\s+Complete\s+(?:Series|Collection)\b.*$"#,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )

        title = title.replacingOccurrences(
            of: #"\s+[-–—]\s+The Complete Series\b.*$"#,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )

        return title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func detectFormats(_ text: String) -> Set<ParsedVideoFormat> {
        var result = Set<ParsedVideoFormat>()
        let lower = text.lowercased()
        if lower.contains("dvd-r") { result.insert(.dvdR) }
        if lower.contains("uhd") || lower.contains("4k ultra") { result.insert(.uhdBluRay) }
        if lower.contains("blu-ray 3d") || lower.contains("blu-ray3d") { result.insert(.bluRay3D) }
        if lower.contains("blu-ray") || lower.contains("bluray") { result.insert(.bluRay) }
        if lower.contains("dvd") && !lower.contains("dvd-r") { result.insert(.dvd) }
        if lower.contains("(video)") || lower.hasSuffix(" video") { result.insert(.video) }
        return result
    }

    private func parseDiscCount(_ text: String) -> Int? {
        let pattern = #"(\d+)\s*(?:DVDs?|Blu-?Rays?|Blue-?Rays?)"#
        let values = allCaptureGroups(pattern, in: text).compactMap { groups in
            groups.count > 1 ? groups[1].flatMap(Int.init) : nil
        }
        return values.isEmpty ? nil : values.reduce(0, +)
    }

    private func extractSeasonNumbers(_ text: String) -> [Int] {
        let pattern = #"(?i)\bSeasons?\s+((?:\d+(?:\.\d+)?)(?:\s*(?:[-–—]|&|and)\s*\d+(?:\.\d+)?)*)"#

        if let match = captureGroups(pattern, in: text),
            let raw = match[safe: 1] ?? nil
        {

            // Normalize all dash characters to a regular hyphen.
            let normalized =
                raw
                .replacingOccurrences(of: "–", with: "-")
                .replacingOccurrences(of: "—", with: "-")
                .replacingOccurrences(
                    of: #"(?i)\s+and\s+"#,
                    with: ",",
                    options: .regularExpression
                )

            let pieces =
                normalized
                .components(separatedBy: CharacterSet(charactersIn: "&,"))
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }

            var numbers: [Int] = []

            for piece in pieces {
                if piece.contains("-") {
                    let ends = piece.split(separator: "-")
                        .compactMap {
                            Int($0.trimmingCharacters(in: .whitespaces))
                        }

                    if ends.count == 2,
                        ends[1] >= ends[0],
                        ends[1] - ends[0] <= 30
                    {
                        numbers.append(contentsOf: ends[0]...ends[1])
                    }
                } else if let number = Int(piece) {
                    numbers.append(number)
                }
            }

            return Array(Set(numbers)).sorted()
        }

        // Also accept forms such as "1st Season" and "2nd Season".
        let ordinalPattern = #"(?i)\b(\d+)(?:st|nd|rd|th)\s+Season\b"#

        if let match = captureGroups(ordinalPattern, in: text),
            match.count > 1,
            let rawNumber = match[1],
            let number = Int(rawNumber)
        {
            return [number]
        }

        return []
    }

    private func expandNumberList(_ value: String) -> [Int] {
        var output: [Int] = []
        for part in value.split(separator: ",") {
            let bits = part.replacingOccurrences(of: "–", with: "-").components(separatedBy: "-")
            if bits.count == 2, let first = Int(bits[0].trimmingCharacters(in: .whitespaces)),
                let last = Int(bits[1].trimmingCharacters(in: .whitespaces)), last >= first, last - first <= 100
            {
                output.append(contentsOf: first...last)
            } else if let number = Int(part.trimmingCharacters(in: .whitespaces)) {
                output.append(number)
            }
        }
        return Array(Set(output)).sorted()
    }

    private func captureGroups(_ pattern: String, in text: String) -> [String?]? {
        guard let expression = try? NSRegularExpression(pattern: pattern),
            let match = expression.firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
        else { return nil }
        return (0..<match.numberOfRanges).map { index in
            guard let range = Range(match.range(at: index), in: text) else { return nil }
            return String(text[range])
        }
    }

    private func allCaptureGroups(_ pattern: String, in text: String) -> [[String?]] {
        guard let expression = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return expression.matches(in: text, range: range).map { match in
            (0..<match.numberOfRanges).map { index in
                guard let range = Range(match.range(at: index), in: text) else { return nil }
                return String(text[range])
            }
        }
    }

    private func firstMatchRange(_ pattern: String, in text: String) -> (range: Range<String.Index>, groups: [String?])?
    {
        guard let expression = try? NSRegularExpression(pattern: pattern),
            let match = expression.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
            let range = Range(match.range, in: text)
        else { return nil }
        let groups = (0..<match.numberOfRanges).map { index -> String? in
            guard let capture = Range(match.range(at: index), in: text) else { return nil }
            return String(text[capture])
        }
        return (range, groups)
    }
}

extension Collection {
    fileprivate subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - Import adapter

/// Maps parsed data into the app's existing SwiftData models. This deliberately leaves
/// disc counts nil for multi-season entries: the document records a group total, not a
/// per-season allocation. Adapt property names here if your model uses different names.
@MainActor
public enum VideoLibraryImporter {
    public static func importResult(_ result: VideoLibraryParseResult, into context: ModelContext) throws {
        for parsed in result.items {
            let item = MediaItem(
                title: parsed.title,
                releaseYear: nil,
                type: parsed.type == .movie ? .movie : .tvShow,
                formats: !parsed.formats.isEmpty ? Set(parsed.formats.compactMap(mapFormat)) : [.dvd],
                discCount: parsed.discCount,
                isCompleteSeries: parsed.isCompleteSeries,
                copies: parsed.copies,
                notes: parsed.notes.joined(separator: "\n")
            )
            // Preserve missing seasons independently of Season objects. Add this property
            // to MediaItem if it is not already present in the app model.
            item.missingSeasonNumbers = parsed.missingSeasonNumbers

            // Preserve the season numbers that are owned.
            item.ownedSeasonNumbers = parsed.seasons
                .filter(\.isOwned)
                .map(\.number)
                .sorted()

            for parsedSeason in parsed.seasons {
                let season = Season(
                    seasonNumber: parsedSeason.number,
                    formats: Set(parsedSeason.formats.compactMap(mapFormat)),
                    knownDiscCount: parsedSeason.knownDiscCount,
                    notes: parsedSeason.notes.joined(separator: "\n")
                )

                season.show = item

                // Import all episodes, including missing episodes.
                for parsedEpisode in parsedSeason.episodes {
                    let episode = Episode(
                        episodeNumber: parsedEpisode.episodeNumber,
                        title: parsedEpisode.title,
                        missing: parsedEpisode.missing
                    )

                    episode.season = season
                    season.episodes.append(episode)
                }

                // Calculate from the parser's episode data.
                season.isCompleteSeason = !parsedSeason.episodes.contains {
                    $0.missing
                }

                item.seasons.append(season)
            }
            context.insert(item)
        }
        try context.save()
    }

    private static func mapFormat(_ format: ParsedVideoFormat) -> MediaFormat? {
        switch format {
        case .dvd: return .dvd
        case .dvdR: return .dvdr
        case .bluRay: return .bluRay
        case .bluRay3D: return .bluRay3D
        case .uhdBluRay: return .uhdBluRay
        case .video: return .video
        }
    }
}
