
import SwiftData
import SwiftUI

/// A review-first import workflow for the Video - DVD.docx file stored in Dropbox.
///
/// Supply the app's existing Dropbox download function as an async closure that
/// returns the DOCX bytes.
///
/// Requirements:
/// - Add VideoLibraryParser.swift to the same app target.
/// - Add ZIPFoundation through Swift Package Manager.
/// - The app's MediaItem model must include:
///     var missingSeasonNumbers: [Int] = []
///
/// Downloading and parsing do not change SwiftData. The user must explicitly
/// confirm before the parsed records are saved.

@MainActor
struct VideoLibraryImportPreviewScreen: View {

    @Environment(\.modelContext) private var modelContext

    /// Adapt the existing Dropbox function to this no-argument async closure.
    let downloadDocument: () async throws -> Data

    /// Called only after the import has successfully saved to SwiftData.
    var onImportComplete: () -> Void = {}

    /// Called when the preview screen should be dismissed.
    var onDismiss: () -> Void = {}

    @State private var parseResult: VideoLibraryParseResult?

    private let selectedFileName = "Video and DVDs.docx"

    @State private var isDownloading = false
    @State private var hasAttemptedDownload = false
    @State private var searchText = ""
    @State private var selectedFilter: PreviewFilter = .all
    @State private var isShowingImportConfirmation = false
    @State private var isShowingError = false
    @State private var errorMessage = ""
    @State private var didImport = false

    private enum PreviewFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case movies = "Movies"
        case shows = "TV Shows"
        case needsReview = "Needs review"

        var id: String { rawValue }
    }

    private var visibleItems: [ParsedVideoItem] {
        guard let items = parseResult?.items else { return [] }

        return items.filter { item in
            let matchesFilter: Bool

            switch selectedFilter {
            case .all:
                matchesFilter = true

            case .movies:
                matchesFilter = item.type == .movie

            case .shows:
                matchesFilter = item.type == .tvShow

            case .needsReview:
                matchesFilter =
                    !item.notes.isEmpty ||
                    !item.missingSeasonNumbers.isEmpty ||
                    item.seasons.contains(where: { !$0.notes.isEmpty })
            }

            let matchesSearch =
                searchText.isEmpty ||
                item.title.localizedCaseInsensitiveContains(searchText) ||
                item.notes.joined(separator: " ")
                    .localizedCaseInsensitiveContains(searchText) ||
                item.seasons.contains(where: {
                    "Season \($0.number)"
                        .localizedCaseInsensitiveContains(searchText)
                })

            return matchesFilter && matchesSearch
        }
    }

    private var movieCount: Int {
        parseResult?.items.filter { $0.type == .movie }.count ?? 0
    }

    private var showCount: Int {
        parseResult?.items.filter { $0.type == .tvShow }.count ?? 0
    }

    private var warningCount: Int {
        parseResult?.issues.filter {
            if case .warning = $0.severity { return true }
            return false
        }.count ?? 0
    }

    private var errorCount: Int {
        parseResult?.issues.filter {
            if case .error = $0.severity { return true }
            return false
        }.count ?? 0
    }

    var body: some View {
        NavigationStack {
            Group {
                if let result = parseResult {
                    previewList(result)
                } else {
                    emptyState
                }
            }
            .navigationTitle("Import Preview")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Task {
                            await downloadAndParseDocument()
                        }
                    } label: {
                        Label(
                            "Reload from Dropbox",
                            systemImage: "arrow.clockwise"
                        )
                    }
                    .disabled(isDownloading)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    if parseResult != nil {
                        Button {
                            isShowingImportConfirmation = true
                        } label: {
                            Label(
                                "Import",
                                systemImage: "square.and.arrow.down"
                            )
                        }
                        .disabled(
                            didImport ||
                            (parseResult?.items.isEmpty ?? true) ||
                            errorCount > 0
                        )
                    }
                }
            }
            .task {
                if !hasAttemptedDownload {
                    await downloadAndParseDocument()
                }
            }
            .confirmationDialog(
                "Import \(parseResult?.items.count ?? 0) records?",
                isPresented: $isShowingImportConfirmation,
                titleVisibility: .visible
            ) {
                Button("Import into Library", role: .destructive) {
                    performImport()
                }

                Button("Cancel", role: .cancel) {
                    // Do not update the Dropbox revision.
                    onDismiss()
                }

            } message: {
                Text(
                    "This saves the previewed movies and TV shows to your library. Review warnings and unparsed entries before continuing."
                )
            }
            .alert("Import Problem", isPresented: $isShowingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
            .alert("Import Complete", isPresented: $didImport) {
                Button("OK", role: .cancel) {
                    onDismiss()
                }
            } message: {
                Text(
                    "The parsed video records were saved to your SwiftData library."
                )
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        ContentUnavailableView {
            Label(
                isDownloading
                    ? "Downloading from Dropbox"
                    : "Video Library Not Loaded",
                systemImage: isDownloading
                    ? "icloud.and.arrow.down"
                    : "doc.text.magnifyingglass"
            )
        } description: {
            Text(
                isDownloading
                    ? "Retrieving Video and DVDs.docx from Dropbox…"
                    : "Download the Dropbox document to preview the movies and TV shows before importing."
            )
        } actions: {
            if isDownloading {
                ProgressView()
            } else {
                Button("Download from Dropbox") {
                    Task {
                        await downloadAndParseDocument()
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isDownloading)
            }
        }
    }

    // MARK: - Preview List

    private func previewList(
        _ result: VideoLibraryParseResult
    ) -> some View {

        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {

                    Label(
                        selectedFileName,
                        systemImage: "doc.text"
                    )
                    .font(.headline)
                    .lineLimit(2)

                    HStack(spacing: 16) {
                        statistic(
                            value: "\(result.items.count)",
                            label: "Records"
                        )

                        statistic(
                            value: "\(movieCount)",
                            label: "Movies"
                        )

                        statistic(
                            value: "\(showCount)",
                            label: "TV Shows"
                        )

                        statistic(
                            value: "\(result.missingSeasons.count)",
                            label: "Missing"
                        )
                    }

                    if warningCount > 0 || errorCount > 0 {
                        Label(
                            "\(warningCount) warnings · \(errorCount) errors",
                            systemImage: errorCount > 0
                                ? "exclamationmark.octagon"
                                : "exclamationmark.triangle"
                        )
                        .font(.subheadline)
                        .foregroundStyle(
                            errorCount > 0 ? .red : .orange
                        )
                    } else {
                        Label(
                            "No parser issues reported",
                            systemImage: "checkmark.circle"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.green)
                    }

                    if didImport {
                        Label(
                            "Imported",
                            systemImage: "checkmark.circle.fill"
                        )
                        .foregroundStyle(.green)
                        .font(.subheadline.weight(.semibold))
                    }
                }
                .padding(.vertical, 4)
            }

            if !result.issues.isEmpty {
                Section("Parser Issues") {
                    ForEach(
                        Array(result.issues.enumerated()),
                        id: \.offset
                    ) { _, issue in

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(
                                    systemName: issueSymbol(issue.severity)
                                )

                                Text(issue.message)
                                    .font(.subheadline.weight(.medium))
                            }
                            .foregroundStyle(
                                issueColor(issue.severity)
                            )

                            if !issue.sourceLine.isEmpty {
                                Text(issue.sourceLine)
                                    .font(.caption.monospaced())
                                    .textSelection(.enabled)
                            }
                        }
                        .padding(.vertical, 3)
                    }
                }
            }

            if !result.ignoredParagraphs.isEmpty {
                Section(
                    "Unparsed Source Text (\(result.ignoredParagraphs.count))"
                ) {
                    ForEach(
                        Array(result.ignoredParagraphs.enumerated()),
                        id: \.offset
                    ) { _, line in

                        Text(line)
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                    }
                }
            }

            if !result.missingSeasons.isEmpty {
                Section(
                    "Missing Seasons (\(result.missingSeasons.count))"
                ) {
                    ForEach(
                        Array(result.missingSeasons.enumerated()),
                        id: \.offset
                    ) { _, missing in

                        VStack(alignment: .leading, spacing: 3) {
                            Text(missing.showTitle)
                                .font(.subheadline.weight(.medium))

                            Text(
                                "Season\(missing.seasonNumbers.count == 1 ? "" : "s"): \(missing.seasonNumbers.map(String.init).joined(separator: ", "))"
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)

                            if let note = missing.note {
                                Text(note)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Text(missing.sourceLine)
                                .font(.caption2.monospaced())
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }

            Section {
                Picker("Show", selection: $selectedFilter) {
                    ForEach(PreviewFilter.allCases) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.segmented)

                if visibleItems.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    ForEach(
                        Array(visibleItems.enumerated()),
                        id: \.offset
                    ) { _, item in

                        ParsedVideoItemRow(item: item)
                    }
                }

            } header: {
                Text("Library Records (\(visibleItems.count))")
            }
        }
        .searchable(
            text: $searchText,
            prompt: "Search titles, seasons, notes"
        )
    }

    // MARK: - Statistics

    private func statistic(
        value: String,
        label: String
    ) -> some View {

        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()

            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Download and Parse

    private func downloadAndParseDocument() async {

        guard !isDownloading else { return }

        isDownloading = true
        hasAttemptedDownload = true
        parseResult = nil
        didImport = false

        defer {
            isDownloading = false
        }

        do {
            // Download the document from Dropbox.
            let docxData = try await downloadDocument()

            guard !docxData.isEmpty else {
                throw DOCXDownloadError.emptyFile
            }

            // Extract paragraphs and parse the document.
            let paragraphs = try DOCXReader.paragraphs(
                from: docxData
            )

            let parsed = VideoLibraryParser().parse(paragraphs)

            parseResult = parsed
            searchText = ""
            selectedFilter = .all

            if parsed.items.isEmpty {
                showError(
                    "The document was downloaded, but no library records were recognized. Check that it contains the expected MISSING and DVD sections."
                )
            }

        } catch {
            showError(
                "Could not download or read Video - DVD.docx from Dropbox: \(error.localizedDescription)"
            )
        }
    }

    // MARK: - Download Errors

    private enum DOCXDownloadError: LocalizedError {

        case emptyFile

        var errorDescription: String? {
            "Dropbox returned an empty document."
        }
    }

    // MARK: - Import

    private func performImport() {

        guard let parseResult else {
            return
        }

        do {
            // Delete the existing collection.
            try VideoStore().deleteCollection(in: modelContext)

            // Import the newly parsed records.
            try VideoLibraryImporter.importResult(
                parseResult,
                into: modelContext
            )

            // Persist the imported records.
            try modelContext.save()

            // Mark the import as successful.
            didImport = true

            // Notify VideosApp that it is safe to save the
            // Dropbox revision.
            onImportComplete()

        } catch {
            // Roll back unsaved changes if the import fails.
            modelContext.rollback()

            showError(
                "The library could not be saved: \(error.localizedDescription)"
            )
        }
    }

    // MARK: - Error Handling

    private func showError(_ message: String) {

        errorMessage = message
        isShowingError = true
    }

    // MARK: - Parser Issue Presentation

    private func issueSymbol(
        _ severity: VideoParseIssue.Severity
    ) -> String {

        switch severity {
        case .warning:
            return "exclamationmark.triangle.fill"

        case .error:
            return "xmark.octagon.fill"
        }
    }

    private func issueColor(
        _ severity: VideoParseIssue.Severity
    ) -> Color {

        switch severity {
        case .warning:
            return .orange

        case .error:
            return .red
        }
    }
}

// MARK: - Parsed Video Item Row

private struct ParsedVideoItemRow: View {

    let item: ParsedVideoItem

    @State private var isExpanded = false

    var body: some View {

        DisclosureGroup(isExpanded: $isExpanded) {

            VStack(alignment: .leading, spacing: 8) {

                if !item.seasons.isEmpty {
                    ForEach(
                        item.seasons.sorted(by: {
                            $0.number < $1.number
                        }),
                        id: \.number
                    ) { season in

                        HStack(alignment: .top) {
                            Text("Season \(season.number)")
                                .font(.subheadline)

                            Spacer()

                            if let count = season.knownDiscCount {
                                Text("\(count) discs")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("Disc count unknown")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }

                        if !season.formats.isEmpty {
                            Text(
                                season.formats.map(\.rawValue)
                                    .sorted()
                                    .joined(separator: ", ")
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }

                        ForEach(season.notes, id: \.self) { note in
                            Text(note)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if !item.missingSeasonNumbers.isEmpty {
                    Label(
                        "Missing seasons: \(item.missingSeasonNumbers.map(String.init).joined(separator: ", "))",
                        systemImage: "exclamationmark.circle"
                    )
                    .font(.caption)
                    .foregroundStyle(.orange)
                }

                if !item.notes.isEmpty {
                    ForEach(item.notes, id: \.self) { note in
                        Text(note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }

                if !item.sourceLines.isEmpty {
                    Text(
                        "Source: \(item.sourceLines.joined(separator: " "))"
                    )
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .textSelection(.enabled)
                }
            }
            .padding(.vertical, 6)

        } label: {

            VStack(alignment: .leading, spacing: 4) {

                Text(item.title)
                    .font(.body.weight(.medium))

                HStack(spacing: 6) {

                    Text(item.type == .movie ? "Movie" : "TV Show")

                    if item.isCompleteSeries {
                        Text("Complete series")
                    }

                    if !item.formats.isEmpty {
                        Text(
                            item.formats.map(\.rawValue)
                                .sorted()
                                .joined(separator: ", ")
                        )
                    }

                    if let count = item.discCount {
                        Text("\(count) discs")
                    }

                    if item.copies > 1 {
                        Text("×\(item.copies)")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            }
        }
    }
}
