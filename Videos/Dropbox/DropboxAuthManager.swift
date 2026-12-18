//
//  DropboxAuthManager.swift
//  JigsawPuzzles
//
//  Created by Abraham Friedman on 11/28/26.
//

import AuthenticationServices
import CryptoKit
import Foundation
import UIKit

enum DropboxError: LocalizedError {
    case missingCredentials
    case unableToSaveCredentials
    case invalidURL
    case invallidResponse
    case apiError(String)
    case authFailed(String)
    case tokenRefreshFailed
    case downloadFailed(String)
    case missingFile(String)

    var errorDescription: String? {
        switch self {
        case .missingCredentials:
            return "App Key or Redirect URI is missing."
        case .unableToSaveCredentials:
            return "Unable to save credentials in Keystore."
        case .invalidURL:
            return "Invalid URL configuration."
        case .invallidResponse:
            return "Invalid HTTP response."
        case .apiError(let statusCode):
            return "API returned with status code \(statusCode)"
        case .authFailed(let msg):
            return "Authentication failed: \(msg)"
        case .tokenRefreshFailed:
            return "Could not refresh the access token. Please sign in again."
        case .downloadFailed(let msg):
            return "File download failed: \(msg)"
        case .missingFile(let dropboxPath):
            return "Dropbox could not find the configured file:\n\(dropboxPath)"
        }
    }
}

private struct TokenResponse: Decodable {
    let access_token: String
    let expires_in: TimeInterval
    let refresh_token: String?
}

@Observable
@MainActor
final class DropboxAuthManager: NSObject,
    ASWebAuthenticationPresentationContextProviding
{
    var hasCredentials: Bool
    var isAuthenticated: Bool

    private var codeVerifier: String = ""

    override init() {
        let key = KeychainHelper.shared.read(.appKey)
        let uri = KeychainHelper.shared.read(.redirectURI)
        let refresh = KeychainHelper.shared.read(.refreshToken)

        self.hasCredentials = !(key?.isEmpty ?? true) && !(uri?.isEmpty ?? true)
        self.isAuthenticated = !(refresh?.isEmpty ?? true)
        super.init()
    }

    func saveCredentials(appKey: String, redirectURI: String) throws {
        do {
            try KeychainHelper.shared.save(
                appKey.trimmingCharacters(in: .whitespacesAndNewlines),
                for: .appKey
            )
            try KeychainHelper.shared.save(
                redirectURI.trimmingCharacters(in: .whitespacesAndNewlines),
                for: .redirectURI
            )
            hasCredentials = true
        } catch {
            throw DropboxError.unableToSaveCredentials
        }

    }

    func signOut() {
        KeychainHelper.shared.clearAll()
        hasCredentials = false
        isAuthenticated = false
    }

    // MARK: - OAuth 2.0 PKCE Flow

    func startOAuthFlow() async throws {
        guard let appKey = KeychainHelper.shared.read(.appKey),
            let redirectURI = KeychainHelper.shared.read(.redirectURI),
            let callbackScheme = URL(string: redirectURI)?.scheme
        else {
            throw DropboxError.missingCredentials
        }

        codeVerifier = generateCodeVerifier()
        let codeChallenge = generateCodeChallenge(from: codeVerifier)

        var components = URLComponents(
            string: "https://dropbox.com/oauth2/authorize"
        )!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: appKey),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "code_challenge", value: codeChallenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "token_access_type", value: "offline"),  // Requests refresh token
        ]

        guard let authURL = components.url else {
            throw DropboxError.invalidURL
        }

        let callbackURL = try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<URL, Error>) in
            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: callbackScheme
            ) { url, error in
                if let error = error {
                    continuation.resume(
                        throwing: DropboxError.authFailed(
                            error.localizedDescription
                        )
                    )
                } else if let url = url {
                    continuation.resume(returning: url)
                } else {
                    continuation.resume(
                        throwing: DropboxError.authFailed(
                            "No callback URL returned."
                        )
                    )
                }
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            print("AUTH URL: \(authURL.absoluteString)")
            session.start()
        }

        guard
            let queryItems = URLComponents(
                url: callbackURL,
                resolvingAgainstBaseURL: false
            )?.queryItems,
            let authCode = queryItems.first(where: { $0.name == "code" })?.value
        else {
            throw DropboxError.authFailed(
                "Authorization code not found in callback."
            )
        }

        try await exchangeCodeForTokens(
            authCode: authCode,
            appKey: appKey,
            redirectURI: redirectURI
        )
        isAuthenticated = true
    }

    private func exchangeCodeForTokens(
        authCode: String,
        appKey: String,
        redirectURI: String
    ) async throws {
        var request = URLRequest(url: URL(string: "https://api.dropboxapi.com/oauth2/token")!)
        request.httpMethod = "POST"
        request.setValue(
            "application/x-www-form-urlencoded",
            forHTTPHeaderField: "Content-Type"
        )

        let bodyParams = [
            "code": authCode,
            "grant_type": "authorization_code",
            "client_id": appKey,
            "redirect_uri": redirectURI,
            "code_verifier": codeVerifier,
        ]
        request.httpBody = formURLEncode(bodyParams).data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
            httpResponse.statusCode == 200
        else {
            let errText = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw DropboxError.authFailed(errText)
        }

        do {
            let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)

            do {
                try persistTokens(tokenResponse)
            } catch {
                throw DropboxError.unableToSaveCredentials
            }
        } catch {
            let rawJSON = String(data: data, encoding: .utf8) ?? "Unreadable data"
            print("Token Decode Error: \(error)\nRaw Response: \(rawJSON)")
            throw DropboxError.authFailed(
                "Token parse error: \(error.localizedDescription)"
            )
        }
    }

    // MARK: - Automatic Token Refresh

    func getValidAccessToken() async throws -> String {
        if let accessToken = KeychainHelper.shared.read(.accessToken),
            let expString = KeychainHelper.shared.read(.tokenExpiration),
            let expTimestamp = Double(expString)
        {
            // Refresh 5 minutes (300 seconds) prior to actual expiration
            if Date().timeIntervalSince1970 < (expTimestamp - 300) {
                return accessToken
            }
        }

        return try await refreshAccessToken()
    }

    private func refreshAccessToken() async throws -> String {
        guard let appKey = KeychainHelper.shared.read(.appKey),
            let refreshToken = KeychainHelper.shared.read(.refreshToken)
        else {
            print("appKey = \(KeychainHelper.shared.read(KeychainKey.appKey) ?? "")")
            print("refreshToken = \(KeychainHelper.shared.read(.refreshToken) ?? "")")
            isAuthenticated = false
            throw DropboxError.tokenRefreshFailed
        }

        var request = URLRequest(url: URL(string: "https://api.dropboxapi.com/oauth2/token")!)
        request.httpMethod = "POST"
        request.setValue(
            "application/x-www-form-urlencoded",
            forHTTPHeaderField: "Content-Type"
        )

        let bodyParams = [
            "grant_type": "refresh_token",
            "refresh_token": refreshToken,
            "client_id": appKey,
        ]
        request.httpBody = formURLEncode(bodyParams).data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
            httpResponse.statusCode == 200
        else {
            isAuthenticated = false
            throw DropboxError.tokenRefreshFailed
        }

        let tokenResponse = try JSONDecoder().decode(
            TokenResponse.self,
            from: data
        )

        do {
            try persistTokens(tokenResponse)
        } catch {
            throw DropboxError.unableToSaveCredentials
        }
        return tokenResponse.access_token
    }

    private func persistTokens(_ response: TokenResponse) throws {
        do {
            try KeychainHelper.shared.save(response.access_token, for: .accessToken)
            let expirationTimestamp =
                Date().timeIntervalSince1970 + response.expires_in
            try KeychainHelper.shared.save(
                String(expirationTimestamp),
                for: .tokenExpiration
            )

            if let refreshToken = response.refresh_token {
                try KeychainHelper.shared.save(refreshToken, for: .refreshToken)
            }
        } catch {
            throw DropboxError.unableToSaveCredentials
        }
    }

    // MARK: - PKCE & Encoding Helpers

    private func generateCodeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private func generateCodeChallenge(from verifier: String) -> String {
        let data = Data(verifier.utf8)
        let hash = SHA256.hash(data: data)
        return Data(hash).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private func formURLEncode(_ params: [String: String]) -> String {
        params.map { key, value in
            let encodedKey =
                key.addingPercentEncoding(
                    withAllowedCharacters: .urlQueryAllowed
                ) ?? key
            let encodedVal =
                value.addingPercentEncoding(
                    withAllowedCharacters: .urlQueryAllowed
                ) ?? value
            return "\(encodedKey)=\(encodedVal)"
        }.joined(separator: "&")
    }

    // MARK: - ASWebAuthenticationPresentationContextProviding

    func presentationAnchor(for session: ASWebAuthenticationSession)
        -> ASPresentationAnchor
    {
        //        UIApplication.shared.connectedScenes
        //            .compactMap { $0 as? UIWindowScene }
        //            .flatMap { $0.windows }
        //            .first { $0.isKeyWindow } ?? ASPresentationAnchor()

        let windowScene =
            UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
            ?? UIApplication.shared.connectedScenes.first as? UIWindowScene

        if let windowScene {
            return windowScene.windows.first { $0.isKeyWindow }
                ?? ASPresentationAnchor(windowScene: windowScene)
        }

        fatalError("No UIWindowScene available to present authentication session.")
    }
}
