import SwiftData
import SwiftUI

struct StatisticsView: View {
    @Query private var items: [MediaItem]

    // MARK: - Overall Totals
    private var totalTitles: Int { items.count }
    private var movieCount: Int { items.filter { $0.type == .movie }.count }
    private var showCount: Int { items.filter { $0.type == .tvShow }.count }
    private var totalSeasonCount: Int { items.reduce(0) { $0 + $1.seasons.count } }
    private var totalKnownDiscs: Int { items.compactMap(\.totalDiscCount).reduce(0, +) }

    private var completeSeriesCount: Int {
        items.filter { $0.type == .tvShow && $0.isCompleteSeries }.count
    }
    private var incompleteSeriesCount: Int {
        items.filter { $0.type == .tvShow && !$0.isCompleteSeries }.count
    }

    private var totalMissingSeasonsCount: Int {
        items.reduce(0) { total, item in
            total + item.missingSeasonCount
        }
    }

    // MARK: - Format Breakdown
    private func count(for format: MediaFormat) -> Int {
        items.filter { $0.displayFormats.contains(format) }.count
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Overview") {
                    LabeledContent("Total Movies & TV Shows", value: "\(totalTitles)")
                    LabeledContent("Movies", value: "\(movieCount)")
                    LabeledContent("TV Shows", value: "\(showCount)")
                }

                Section("TV Series") {
                    LabeledContent("Complete", value: "\(completeSeriesCount)")
                    LabeledContent("Incomplete", value: "\(incompleteSeriesCount)")
                }

                Section("Seasons") {
                    LabeledContent("Seasons in Library", value: "\(totalSeasonCount)")
                    LabeledContent("Missing Seasons", value: "\(totalMissingSeasonsCount)")
                }

                Section("Physical Media") {
                    LabeledContent("Known Discs", value: "\(totalKnownDiscs)")
                }

                Section("Titles by Format") {
                    ForEach(MediaFormat.allCases) { format in
                        HStack {
                            BadgeView(format: format)
                            Spacer()
                            Text("\(count(for: format))")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Statistics")
            .overlay {
                if items.isEmpty {
                    ContentUnavailableView(
                        "No Statistics Yet",
                        systemImage: "chart.bar",
                        description: Text("Add movies or TV shows to your collection to see stats.")
                    )
                }
            }
        }
    }
}

#Preview {
    StatisticsView()
        .modelContainer(PreviewData.container)
}
