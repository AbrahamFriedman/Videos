import SwiftData
import SwiftUI

@main
struct VideosApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext
    @AppStorage("dropboxPath") private var dropboxPath: String =
        "/Videos and DVDs.docx"

    @State private var authManager: DropboxAuthManager
    @State private var dropboxFileService: DropboxFileService
    @State private var didEnterBackground = true // Starts true so it runs on initial launch
    @State private var isInitialLoading = true
    @State private var hasNewFile = false
    
    private let container: ModelContainer

    init() {
        let auth = DropboxAuthManager()
        _authManager = State(initialValue: auth)
        _dropboxFileService = State(initialValue: DropboxFileService(authManager: auth))
        
        do {
            container = try ModelContainer(for: MediaItem.self, Season.self, Episode.self)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(authManager)
                .environment(dropboxFileService)
                .overlay {
                    if isInitialLoading || hasNewFile {
                        ZStack {
                            VideoLibraryImportPreviewScreen(
                                downloadDocument: {
                                    try await dropboxFileService.downloadFile(dropboxPath: dropboxPath)
                                },
                                onDismiss: {
                                    isInitialLoading = false
                                    hasNewFile = false
                                }
                            )
                        }
//                        ZStack {
//                            Color(.systemBackground)
//                                .ignoresSafeArea()
//                            
//                            ProgressView("Loading videos...")
//                                .controlSize(.large)
//                        }
                    }
                }
                .onChange(of: scenePhase) { oldPhase, newPhase in
                    if newPhase == .background {
                        didEnterBackground = true
                    } else if newPhase == .active && didEnterBackground {
                        didEnterBackground = false
                        // Runs on initial launch AND whenever returning from background
                        Task {
                            await loadInitialCollectionAndCheckDropbox()
                        }
                    }
                }
        }
        .modelContainer(container)
    }

    @MainActor
    private func loadInitialCollectionAndCheckDropbox() async {
        defer { isInitialLoading = false }
        
        hasNewFile = await isNewFile()
        
//        if !hasNewFile {
//            isInitialLoading = false
//        }
//        _ = await VideoStore().syncVideoData(
//            dropboxFileService: dropboxFileService,
//            dropboxPath: dropboxPath,
//            in: container.mainContext
//        )
    }
    
    @MainActor
    private func isNewFile() async -> Bool {
        do {
            return try await VideoStore().isNewFile(dropboxFileService: dropboxFileService, dropboxPath: dropboxPath, in: container.mainContext)
        } catch {
            print("Error checking for new file: \(error)")
            return false
        }
    }
}
