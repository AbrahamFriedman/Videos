//
//  SettingsView.swift
//  JigsawPuzzles
//
//  Created by Abraham Friedman on 11/15/26.
//

import AuthenticationServices
import Foundation
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
//    @AppStorage("dropboxPath") private var dropboxPath: String =
//        "/Videos and DVDs.docx"
    @DropboxPath private var dropboxPath
    
    @State private var draftDropboxPath = ""
    @State private var draftPrimaryPuzzleCount = 75

    var body: some View {
        NavigationStack {
            Form {
                Section("Dropbox") {
                    TextField("Dropbox file path", text: $draftDropboxPath)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            .onAppear {
                draftDropboxPath = dropboxPath
            }
            .formStyle(.grouped)  //?
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        dropboxPath = draftDropboxPath
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview("Settings") {
    SettingsView()
}
