//
//  OOXMLReader.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import Foundation
import Compression


enum OOXMLReader {
    static func documentXML(from data: Data) throws -> Data {
        let bytes = [UInt8](data)
        guard let end = findEndOfCentralDirectory(bytes) else { throw VideoImportError.unsupportedDocument }
        let entryCount = Int(u16(bytes, end + 10))
        var cursor = Int(u32(bytes, end + 16))

        for _ in 0..<entryCount {
            guard u32(bytes, cursor) == 0x02014b50 else { throw VideoImportError.unsupportedDocument }
            let method = Int(u16(bytes, cursor + 10))
            let compressedSize = Int(u32(bytes, cursor + 20))
            let uncompressedSize = Int(u32(bytes, cursor + 24))
            let nameLength = Int(u16(bytes, cursor + 28))
            let extraLength = Int(u16(bytes, cursor + 30))
            let commentLength = Int(u16(bytes, cursor + 32))
            let localOffset = Int(u32(bytes, cursor + 42))
            let name = String(bytes: bytes[(cursor + 46)..<(cursor + 46 + nameLength)], encoding: .utf8)

            if name == "word/document.xml" {
                let localNameLength = Int(u16(bytes, localOffset + 26))
                let localExtraLength = Int(u16(bytes, localOffset + 28))
                let payloadStart = localOffset + 30 + localNameLength + localExtraLength
                let payload = Data(bytes[payloadStart..<(payloadStart + compressedSize)])
                if method == 0 { return payload }
                guard method == 8 else { throw VideoImportError.unsupportedDocument }
                return try inflate(payload, expectedSize: uncompressedSize)
            }
            cursor += 46 + nameLength + extraLength + commentLength
        }
        throw VideoImportError.missingDocumentXML
    }

    private static func findEndOfCentralDirectory(_ bytes: [UInt8]) -> Int? {
        let start = max(0, bytes.count - 65_557)
        guard bytes.count >= 22 else { return nil }
        for index in stride(from: bytes.count - 22, through: start, by: -1) where u32(bytes, index) == 0x06054b50 {
            return index
        }
        return nil
    }

    private static func inflate(_ data: Data, expectedSize: Int) throws -> Data {
        var result = Data(count: expectedSize)
        let decoded = result.withUnsafeMutableBytes { destination in
            data.withUnsafeBytes { source in
                compression_decode_buffer(
                    destination.bindMemory(to: UInt8.self).baseAddress!,
                    expectedSize,
                    source.bindMemory(to: UInt8.self).baseAddress!,
                    data.count,
                    nil,
                    COMPRESSION_ZLIB
                )
            }
        }
        guard decoded == expectedSize else { throw VideoImportError.unsupportedDocument }
        result.count = decoded
        return result
    }

    private static func u16(_ bytes: [UInt8], _ offset: Int) -> UInt16 {
        UInt16(bytes[offset]) | (UInt16(bytes[offset + 1]) << 8)
    }

    private static func u32(_ bytes: [UInt8], _ offset: Int) -> UInt32 {
        UInt32(bytes[offset]) | (UInt32(bytes[offset + 1]) << 8) | (UInt32(bytes[offset + 2]) << 16) | (UInt32(bytes[offset + 3]) << 24)
    }
}
