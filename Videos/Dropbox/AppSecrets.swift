//
//  AppSecrets.swift
//  Videos
//
//  Created by Abraham Friedman on 12/21/26.
//

import Foundation

// This reads the applications bundle which keeps the responsibility of retrieving application-specific configurations separate from the DropboxKit.
enum AppSecrets {
    static var dropboxAppKey: String {
        guard let key = Bundle.main.object(forInfoDictionaryKey: "DropboxAppKey") as? String,
              !key.isEmpty,
              !key.hasPrefix("$(") else {
            fatalError("Missing DROPBOX_APP_KEY. Ensure Secrets.xcconfig is configured.")
        }
        return key
    }
    
    static var dropboxRedirectURI: String {
        guard let uri = Bundle.main.object(forInfoDictionaryKey: "DropboxRedirectURI") as? String,
              !uri.isEmpty,
              !uri.hasPrefix("$(") else {
            fatalError("Missing DROPBOX_REDIRECT_URI. Ensure Secrets.xcconfig is configured.")
        }
        return uri
    }
}
