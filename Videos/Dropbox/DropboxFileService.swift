//
//  DropboxFileService.swift
//  JigsawPuzzles
//
//  Created by Abraham Friedman on 11/28/26.
//

import Foundation

@Observable
@MainActor
final class DropboxFileService {
    private let authManager: DropboxAuthManager
    
    init(authManager: DropboxAuthManager) {
        self.authManager = authManager
    }
    
    func downloadFile(dropboxPath: String) async throws -> Data {
        let token = try await authManager.getValidAccessToken()
        
        var request = URLRequest(url: URL(string: "https://content.dropboxapi.com/2/files/download")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        // Ensure path starts with "/"
        let normalizedPath = dropboxPath.hasPrefix("/") ? dropboxPath : "/\(dropboxPath)"
        let apiArg = ["path": normalizedPath]
        let jsonData = try JSONSerialization.data(withJSONObject: apiArg)
        if let jsonString = String(data: jsonData, encoding: .utf8) {
            request.setValue(jsonString, forHTTPHeaderField: "Dropbox-API-Arg")
        }
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let errorMessage = String(data: data, encoding: .utf8) ?? "HTTP Error"
            throw DropboxError.downloadFailed(errorMessage)
        }
        
        return data
    }
    
    func getFileMetadata(dropboxPath: String) async throws -> DropboxFileMetadata {
        let token = try await authManager.getValidAccessToken()
        
        // Note: Uses "api.dropboxapi.com" instead of "content.dropboxapi.com"
        var request = URLRequest(url: URL(string: "https://api.dropboxapi.com/2/files/get_metadata")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Ensure path starts with "/"
        let normalizedPath = dropboxPath.hasPrefix("/") ? dropboxPath : "/\(dropboxPath)"
        let body: [String: Any] = [
            "path": normalizedPath,
            "include_deleted": false
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let errorMessage = String(data: data, encoding: .utf8) ?? "HTTP Error"
            // Update this to match your DropboxError enum cases if needed
            throw DropboxError.downloadFailed(errorMessage)
        }
        
        return try JSONDecoder().decode(DropboxFileMetadata.self, from: data)
    }
    
    func uploadFile(data: Data, dropboxPath: String) async throws {
        
    }
}


struct DropboxFileMetadata: Decodable, Sendable {
    let id: String
    let name: String
    let pathDisplay: String?
    let rev: String
    let size: Int
    let serverModified: String

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case pathDisplay = "path_display"
        case rev
        case size
        case serverModified = "server_modified"
    }
}
