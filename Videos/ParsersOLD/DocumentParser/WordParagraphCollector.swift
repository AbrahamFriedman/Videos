//
//  WordParagraphCollector.swift
//  JigsawPuzzles
//
//  Created by Abraham Friedman on 11/21/26.
//

import Foundation

/// A delegate that collects all the paragraphs from the file.
final class WordParagraphCollector: NSObject, XMLParserDelegate {
    var paragraphs: [Paragraph] = []
    private var text = ""
    private var inParagraph = false
    private var isBold = false
    private var isUnderlined = false
    private var indentation = 0
    
    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes: [String: String] = [:]
    ) {
        switch elementName {
        case "w:p":
            // Reset state at the start of every new paragraph
            inParagraph = true
            text = ""
            indentation = 0
        case "w:b":
            isBold = true
        case "w:u":
            isUnderlined = attributes["w:val"] != "none"
        case "w:ind":
            indentation =
                Int(attributes["w:left"] ?? attributes["w:start"] ?? "0") ?? 0
            
        case "w:pStyle":
            let styleValue = attributes["w:val"]
//            if styleValue == "Heading2" {
//                isCompanyTitle = true
//            }
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard inParagraph else { return }
        text += string
//        if isBold && isUnderlined { containsCompanyFormatting = true }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        switch elementName {
        case "w:b": isBold = false
        case "w:u": isUnderlined = false
        case "w:p":
            let leadingSpaces = text.prefix { $0 == " " }.count
            paragraphs.append(
                Paragraph(text: text)
            )
            inParagraph = false
        default:
            break
        }
    }
    
    func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
        print("XMLParser error at line \(parser.lineNumber), column \(parser.columnNumber): \(parseError.localizedDescription)")
    }
}
