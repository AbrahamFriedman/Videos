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

    private func formatCount(for format: MediaFormat) -> Int {
        items.filter { $0.displayFormats.contains(format) }.count
    }

    // MARK: - Blue Color Palette

    private let lightBlue = Color(red: 0.94, green: 0.97, blue: 1.0)
    private let sectionBlue = Color(red: 0.87, green: 0.93, blue: 0.99)
    private let mediumBlue = Color(red: 0.20, green: 0.43, blue: 0.70)
    private let darkBlue = Color(red: 0.10, green: 0.25, blue: 0.48)

    // MARK: - Statistic Row

    private func statisticRow(_ title: String, value: Int) -> some View {
        LabeledContent(title) {
            Text("\(value)")
                .fontWeight(.semibold)
                .foregroundStyle(darkBlue)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Overview") {
                    statisticRow("Total Movies & TV Shows", value: totalTitles)
                    statisticRow("Movies", value: movieCount)
                    statisticRow("TV Shows", value: showCount)
                }

                Section("TV Series") {
                    statisticRow("Complete", value: completeSeriesCount)
                    statisticRow("Incomplete", value: incompleteSeriesCount)
                }

                Section("Seasons") {
                    statisticRow("Seasons in Library", value: totalSeasonCount)
                    statisticRow("Missing Seasons", value: totalMissingSeasonsCount)
                }

                Section("Physical Media") {
                    statisticRow("Known Discs", value: totalKnownDiscs)
                }

                Section("Titles by Format") {
                    ForEach(MediaFormat.allCases) { format in
                        HStack {
                            BadgeView(format: format)
                            Spacer()
                            Text("\(formatCount(for: format))")
                                .fontWeight(.semibold)
                                .foregroundStyle(darkBlue)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(lightBlue)
            .tint(mediumBlue)
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(darkBlue, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Statistics")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                }
            }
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
