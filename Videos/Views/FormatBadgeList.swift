//
//  FormatBadgeList.swift
//  Videos
//
//  Created by Abraham Friedman on 12/19/26.
//

import SwiftUI

struct FormatBadgeList: View {
    let formats: Set<MediaFormat>
    var alignment: HorizontalAlignment = .leading

    // Preserves a consistent, predictable badge order regardless of Set iteration order
    private static let displayOrder: [MediaFormat] = [
        .dvd, .dvdr, .bluRay, .bluRay3D, .uhdBluRay, .video
    ]

    private var sortedFormats: [MediaFormat] {
        Self.displayOrder.filter { formats.contains($0) }
    }

    var body: some View {
        if !sortedFormats.isEmpty {
            FlowLayout(alignment: alignment, horizontalSpacing: 7, verticalSpacing: 8) {
                ForEach(sortedFormats, id: \.self) { format in
                    BadgeView(format: format)
                        .accessibilityLabel(format.displayName)
                }
            }
            .padding(.vertical, 2)
        }
    }
}


#Preview {
    @Previewable @State var selectedFormats: Set<MediaFormat> = [.bluRay, .uhdBluRay]
    
    FormatBadgeList(formats: selectedFormats)
        .padding()
}
