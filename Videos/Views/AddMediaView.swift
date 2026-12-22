import SwiftData
import SwiftUI

struct AddMediaView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var type: MediaType = .movie
    @State private var selectedFormats: Set<MediaFormat> = [.bluRay]
    @State private var isCompleteSeries = false
    @State private var discCount: Int? = 1
    @State private var initialSeasonsCount = 1
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Type", selection: $type) {
                        ForEach(MediaType.allCases) { mediaType in
                            Text(mediaType.displayName).tag(mediaType)
                        }
                    }
                    .pickerStyle(.segmented)

                    TextField("Title", text: $title)
                }

                Section("Formats") {
                    ForEach(MediaFormat.allCases) { format in
                        Toggle(
                            format.displayName,
                            isOn: Binding(
                                get: { selectedFormats.contains(format) },
                                set: { isOwned in
                                    if isOwned {
                                        selectedFormats.insert(format)
                                    } else {
                                        selectedFormats.remove(format)
                                    }
                                }
                            )
                        )
                    }
                }

                Section {
                    if type == .movie {
                        OptionalDiscStepper(title: "Known Disc Count", discCount: $discCount)
                    } else {
                        Toggle("Complete Series", isOn: $isCompleteSeries)
                        Stepper("Seasons to create: \(initialSeasonsCount)", value: $initialSeasonsCount, in: 0...30)
                    }
                }

                Section("Notes") {
                    TextField("Optional notes", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .autoDismissKeyboard(watching: "\(title)\(notes)")
            .navigationTitle("Add to Collection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveItem() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func saveItem() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespaces)

        if type == .movie {
            let movie = MediaItem(
                title: trimmedTitle,
                type: .movie,
                formats: selectedFormats,
                discCount: discCount,
                notes: notes
            )
            modelContext.insert(movie)
        } else {
            let seasons = (1...initialSeasonsCount).map { number in
                Season(seasonNumber: number, formats: selectedFormats, knownDiscCount: discCount)
            }
            let show = MediaItem(
                title: trimmedTitle,
                type: .tvShow,
                notes: notes,
                seasons: seasons
            )
            modelContext.insert(show)
        }
        dismiss()
    }
}

struct OptionalDiscStepper: View {
    let title: String
    @Binding var discCount: Int?
    var range: ClosedRange<Int> = 1...50

    var body: some View {
        Toggle(
            title,
            isOn: Binding(
                get: { discCount != nil },
                set: { isKnown in
                    discCount = isKnown ? (discCount ?? 1) : nil
                }
            )
        )

        if let count = discCount {
            Stepper(
                count == 1 ? "1 Disc" : "\(count) Discs",
                value: Binding(
                    get: { count },
                    set: { discCount = $0 }
                ),
                in: range
            )
        }
    }
}

#Preview {
    AddMediaView()
        .modelContainer(PreviewData.container)
}
