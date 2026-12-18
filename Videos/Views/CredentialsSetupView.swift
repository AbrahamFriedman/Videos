//
//  CredentialsSetupView.swift
//  JigsawPuzzles
//
//  Created by Abraham Friedman on 12/6/26.
//

import SwiftUI

/// First-Launch Credentials Form
/// Sets the authentication credentials used to access Dropbox. Requires the App Key and the Redirect URI.
///
/// - Parameters:
///     - authManager: Manages authentication for Dropbox service.
///
/// - State:
///     - appKey: The App Key as stored in the Dropbox Console for the specific Dropbox app.
///     - redirectURI: The Redirect URI as stored in the Dropbox Console for the specific Dropbox app.
struct CredentialsSetupView: View {
    @Environment(DropboxAuthManager.self) private var authManager

    @State private var appKey = ""
    @State private var redirectURI = ""

    @State private var errorMessage: String? = nil

    var body: some View {
        Form {
            Section(
                header: Text("Dropbox App Configuration"),
                footer: Text(
                    "Open the Dropbox Developer Console to the JigsawPuzzles App:\n\nhttps://www.dropbox.com/developers/console/apps/ujesyoyxzdak241/settings\n\nApp key is under Credentials.\n\nRedirect URIs is under OAuth 2.\n\nPKCE does not require an App Secret."
                )
            ) {
                TextField("App Key", text: $appKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                TextField("Redirect URI (e.g. db-xyz://auth)", text: $redirectURI)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
            }

            Button("Save to Keychain") {
                do {
                    try authManager.saveCredentials(appKey: appKey, redirectURI: redirectURI)
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
            .disabled(
                appKey.trimmingCharacters(in: .whitespaces).isEmpty
                    || redirectURI.trimmingCharacters(in: .whitespaces).isEmpty
            )
        }
        .navigationTitle("Initial Setup")
        
        if let errorMessage {
            Text(errorMessage)
                .foregroundStyle(.red)
                .font(.footnote)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
}

#Preview {
    CredentialsSetupView()
        .environment(DropboxAuthManager())
}
