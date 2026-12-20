//
//  MainView.swift
//  JigsawPuzzles
//
//  Created by Abraham Friedman on 12/8/26.
//

import SwiftData
import SwiftUI

struct MainView: View {
    var body: some View {
        TabView {
            Tab("Missing", systemImage: "tv") {
                MissingSeasonsView()
            }

            Tab("Collection", systemImage: "film.stack") {
                LibraryListView()
            }

            Tab("Statistics", systemImage: "chart.bar") {
                StatisticsView()
            }
        }
    }
}

#Preview {
    MainView()
        .modelContainer(PreviewData.container)
}
