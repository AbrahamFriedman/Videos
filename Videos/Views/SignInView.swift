//
//  SignInView.swift
//  JigsawPuzzles
//
//  Created by Abraham Friedman on 12/6/26.
//

import SwiftUI
import DropboxKit

/// Performs OAuth login to Dropbox once the authentication credentials have been set up
///
/// - Parameters:
///     - authManager: Manages authentication for Dropbox service.
///
/// - State:
///     - isLoading: Indicates the authentication is being set up.
///     - errorMessage: Error message
struct SignInView: View {
    /// Manages authentication for Dropbox service.
    @Environment(DropboxAuthManager.self) private var authManager

    @State private var isLoading = false
    @State private var errorMessage: String? = nil

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "externaldrive.badge.icloud")
                .font(.system(size: 60))
                .foregroundStyle(.blue)

            Text("Connect to Dropbox")
                .font(.title2.bold())

            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Button {
                Task {
                    isLoading = true
                    errorMessage = nil
                    do {
                        try await authManager.startOAuthFlow()
                    } catch {
                        errorMessage = error.localizedDescription
                    }
                    isLoading = false
                }
            } label: {
                if isLoading {
                    ProgressView()
                } else {
                    Text("Sign in with Dropbox")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal)
            .disabled(isLoading)

            Button("Sign Out", role: .destructive) {
                errorMessage = nil
                authManager.signOut()
            }
            .font(.footnote)
        }
        .navigationTitle("Authenticate")
    }
}

#Preview {
    SignInView()
        .environment(
            DropboxAuthManager(
                appKey: AppSecrets.dropboxAppKey,
                redirectURI: AppSecrets.dropboxRedirectURI
            )
        )
}
