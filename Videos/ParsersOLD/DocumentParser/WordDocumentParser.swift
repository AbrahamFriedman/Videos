//
//  WordDocumentParser.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import Foundation

struct Paragraph {
    var text: String
}

/// Parse the XML to extract a list of videos.
struct WordDocumentParser {
    func parse(xml: Data) -> [ImportedVideo] {
//        if let text = String(data: xml.prefix(10000), encoding: .utf8) {
//            print(text)
//        }
        print("XML: \(xml)")
        // Set up the XMLParser.delegate that will collect all the paragraphs when parsed by  XMLParser.parser().
        // The delegate in this instance is the WordParagraph Collector.
        let collector = WordParagraphCollector()
        let parser = XMLParser(data: xml)
        parser.delegate = collector
        parser.parse()

        // Once the paragraphs have been collected, iterate over them to pull out the video title and create a video instance
        // which is added to the list of videos.
        var videos: [ImportedVideo] = []

        for paragraph in collector.paragraphs {
            let text = paragraph.text.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            guard !text.isEmpty else { continue }

            guard let video = parseVideo(text)
            else {
                continue
            }
            videos.append(video)
        }
        return videos
    }

    /// Parse a line of text containing the information about the video.
    ///  The format of the line is: <video title> <piece count> <(Eps. #-#) || (# DVDs) || (? DVDs) || (# Blu-Rays) || (DVD-R) || (avi) || (comment) || (#) || (MISSING)
    func parseVideo(_ text: String) -> ImportedVideo? {
        // The Swift extended string literal (#"..."#) defines a regular expression that parses a line containing a label or title,
        // a numeric value (with optional commas), and an optional parenthetical note at the end.
        //
        // Pattern Breakdown
        // • ^ — Anchors the match to the start of the string or line.
        // • (.*?) (Capture Group 1) — Lazily matches any character zero or more times (.*?).
        //   Using lazy matching ensures it stops as early as possible before the whitespace preceding the number.
        // • \s+ — Matches one or more whitespace characters separating the label from the number.
        // • (\d[\d,]*) (Capture Group 2) — Matches a required starting digit (\d), followed by zero or more digits or commas ([\d,]*).
        //    This captures numbers like 42 or 1,250,000.
        // • \s* — Matches zero or more optional whitespace characters between the number and the trailing parentheses.
        // • (?:\(([^)]*)\))? — An optional non-capturing group ((?: ... )?) for parenthetical text:
        //    • \( and \) — Match literal opening and closing parentheses.
        //    • ([^)]*) (Capture Group 3) — Matches any character except a closing parenthesis zero or more times, capturing the inner text.
        // • $ — Anchors the match to the end of the string or line.
        
        let pattern = #"^(.*?)\s+(\d[\d,]*)\s*(?:\(([^)]*)\))?$"#
        
        let regex = try! NSRegularExpression(pattern: pattern)
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range),
            let titleRange = Range(match.range(at: 1), in: text),
            let piecesRange = Range(match.range(at: 2), in: text)
        else { return nil }

        let title = String(text[titleRange]).trimmingCharacters(
            in: .whitespaces
        )
        guard
            let pieces = Int(
                String(text[piecesRange]).replacingOccurrences(
                    of: ",",
                    with: ""
                )
            ), !title.isEmpty
        else {
            return nil
        }

        let parenthetical =
            match.range(at: 3).location == NSNotFound
            ? nil
            : Range(match.range(at: 3), in: text).map {
                String(text[$0]).trimmingCharacters(in: .whitespaces)
            }
        var completionDate: Date?
        var setPosition: Int?
        var setSize: Int?
        var copyCount = 1
        var note: String?

        if let parenthetical, !parenthetical.isEmpty {
            if parenthetical.contains("/") {
                completionDate = Self.dateFormatter.date(from: parenthetical)
                note = completionDate == nil ? parenthetical : nil
            } else if let setMatch = parenthetical.wholeMatch(
                of: /(?<position>\d+)\s+in\s+(?<size>\d+)\s+[Ss]et/
            ) {
                setPosition = Int(setMatch.output.position)
                setSize = Int(setMatch.output.size)
            } else if let copies = Int(parenthetical) {
                copyCount = copies
            } else {
                note = parenthetical
            }
        }

        return ImportedVideo(
            title: title,
            pieceCount: pieces,
            note: note,
            completionDate: completionDate,
            setPosition: setPosition,
            setSize: setSize,
            copyCount: copyCount
        )
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "M/d/yy"
        return formatter
    }()
}
