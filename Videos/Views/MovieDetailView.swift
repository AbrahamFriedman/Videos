//
//  MovieDetailView.swift
//  Videos
//
//  Created by Abraham Friedman on 12/18/26.
//

import SwiftUI



struct MovieDetailView: View {
    let movie: MediaItem

    var body: some View {
        List {
            Section("Movie") {
                if let year = movie.releaseYear {
                    LabeledContent("Release year", value: String(year))
                }
//                LabeledContent("Format", value: movie.displayFormats)
                if let discs = movie.discCount {
                    LabeledContent("Discs", value: String(discs))
                }
                LabeledContent("Copies", value: String(movie.copies))
            }
            
            Section("Note") {
                if !movie.notes.isEmpty {
                    Text(movie.notes)
                }
            }
        }
        .navigationTitle(movie.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
#Preview {
    MovieDetailView(movie: PreviewData.tvShow1)
}
