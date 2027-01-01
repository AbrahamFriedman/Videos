import SwiftData
import SwiftUI
import DropboxKit

@main
struct VideosApp: App {

    // MARK: - Environment

    @Environment(\.scenePhase) private var scenePhase

    @DropboxPath private var dropboxPath
    @DropboxRevision private var savedRevision

    // MARK: - Dropbox Services

    @State private var authManager: DropboxAuthManager
    @State private var dropboxFileService: DropboxFileService

    // MARK: - Import State

    @State private var shouldLoad = false
    @State private var previousRevision = ""
    @State private var didEnterBackground = true
    @State private var isCheckingForUpdates = false

    // MARK: - SwiftData

    private let container: ModelContainer

    // MARK: - Initialization

    init() {
        // Initialize Dropbox authentication using this app's configuration.
        let auth = DropboxAuthManager(
            appKey: AppSecrets.dropboxAppKey,
            redirectURI: AppSecrets.dropboxRedirectURI
        )

        _authManager = State(initialValue: auth)

        // Initialize the Dropbox file service.
        _dropboxFileService = State(
            initialValue: DropboxFileService(authManager: auth)
        )

        // Initialize SwiftData.
        do {
            container = try ModelContainer(
                for: MediaItem.self,
                Season.self,
                Episode.self
            )
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    // MARK: - Main Scene

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(authManager)
                .environment(dropboxFileService)

                // Show the import preview when a new revision is found.
                .overlay {
                    if shouldLoad {
                        VideoLibraryImportPreviewScreen(

                            downloadDocument: {
                                try await dropboxFileService.downloadFile(
                                    dropboxPath: dropboxPath
                                )
                            },

                            // Called only after a successful SwiftData save.
                            onImportComplete: {
                                savedRevision = previousRevision

                                print(
                                    "Saved Dropbox revision: \(savedRevision)"
                                )
                            },

                            // Dismiss without changing the saved revision.
                            onDismiss: {
                                shouldLoad = false
                            }
                        )
                    }
                }

                // Monitor app activation and background transitions.
                .onChange(of: scenePhase) { _, newPhase in

                    switch newPhase {

                    case .background:
                        didEnterBackground = true

                    case .active:
                        if didEnterBackground {
                            didEnterBackground = false

                            Task {
                                await shouldLoadNewFile()
                            }
                        }

                    default:
                        break
                    }
                }
        }
        .modelContainer(container)
    }

    // MARK: - Dropbox Revision Checking

    @MainActor
    private func shouldLoadNewFile() async {
        // Prevent overlapping Dropbox checks.
        guard !isCheckingForUpdates else { return }

        // Don't check while the import preview is already displayed.
        guard !shouldLoad else { return }

        isCheckingForUpdates = true

        defer {
            isCheckingForUpdates = false
        }

        do {
            let revision = try await VideoStore().revisionToImport(
                dropboxFileService: dropboxFileService,
                dropboxPath: dropboxPath
            )

            if let revision {
                // Remember the revision that needs importing.
                previousRevision = revision

                shouldLoad = true

                print("New Dropbox revision detected: \(revision)")
            } else {
                shouldLoad = false

                print("Dropbox file is already up to date.")
            }
        } catch {
            print(
                "Error checking for new Dropbox file: \(error.localizedDescription)"
            )
        }
    }
}
