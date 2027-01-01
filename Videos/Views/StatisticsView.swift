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
        HStack {
            Text(title)
                .foregroundStyle(darkBlue)

            Spacer()

            Text("\(value)")
                .font(.body)
                .fontWeight(.bold)
                .foregroundStyle(darkBlue)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                StatisticsCard(title: "Overview") {
                    statisticRow("Total Movies & TV Shows", value: totalTitles)
                    statisticRow("Movies", value: movieCount)
                    statisticRow("TV Shows", value: showCount)
                }

                StatisticsCard(title: "TV Series") {
                    statisticRow("Complete", value: completeSeriesCount)
                    statisticRow("Incomplete", value: incompleteSeriesCount)
                }

                StatisticsCard(title: "Seasons") {
                    statisticRow("Seasons in Library", value: totalSeasonCount)
                    statisticRow("Missing Seasons", value: totalMissingSeasonsCount)
                }

                StatisticsCard(title: "Physical Media") {
                    statisticRow("Known Discs", value: totalKnownDiscs)
                }

                StatisticsCard(title: "Titles by Format") {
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
            .listStyle(.plain)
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


private struct StatisticsCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    private let darkBlue = Color(
        red: 0.10, green: 0.25, blue: 0.48
    )

    private let cardBlue = Color(
        red: 0.88, green: 0.93, blue: 0.99
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // Section heading
            Text(title)
                .font(.headline)
                .fontWeight(.bold)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(darkBlue)

            // Section contents
            VStack(alignment: .leading, spacing: 14) {
                content
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBlue)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(darkBlue.opacity(0.35), lineWidth: 1)
        }
        .shadow(color: darkBlue.opacity(0.20), radius: 5, y: 3)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(
            EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16)
        )
    }
}


#Preview {
    StatisticsView()
        .modelContainer(PreviewData.container)
}
