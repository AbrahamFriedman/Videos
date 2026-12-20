//
//  FormatBadgePickerView.swift
//  Videos
//
//  Created by Abraham Friedman on 12/19/26.
//

import SwiftUI

// MARK: - Compact, tappable format badges

/// Displays every supported format as a compact badge. Tapping a badge adds or
/// removes that format from the bound SwiftData Set<MediaFormat>.
///
/// BadgeView.swift must be included in the app target. Selected formats use the
/// format-specific BadgeView colors; unselected formats use the neutral style.
struct FormatBadgePicker: View {
    @Binding var formats: Set<MediaFormat>

    private let availableFormats: [MediaFormat] = [
        .dvd, .dvdr, .bluRay, .bluRay3D, .uhdBluRay, .video,
    ]

    var body: some View {
        FlowLayout(horizontalSpacing: 7, verticalSpacing: 8) {
            ForEach(availableFormats, id: \.self) { format in
                let isSelected = formats.contains(format)
                Button {
                    var updated = formats
                    if isSelected {
                        updated.remove(format)
                    } else {
                        updated.insert(format)
                    }
                    formats = updated
                } label: {
                    Group {
                        if isSelected {
                            BadgeView(format: format)
                        } else {
                            BadgeView(text: format.displayName, style: .neutral)
                        }
                    }
                    .overlay {
                        Capsule()
                            .stroke(isSelected ? Color.clear : Color.secondary.opacity(0.25), lineWidth: 1)
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(format.displayName)
                .accessibilityValue(isSelected ? "Selected" : "Not selected")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.vertical, 2)
    }
}

struct FlowLayout: Layout {

    var alignment: HorizontalAlignment = .leading
    var horizontalSpacing: CGFloat = 8
    var verticalSpacing: CGFloat = 8

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {

        guard !subviews.isEmpty else {
            return .zero
        }

        let maxWidth = proposal.width ?? .infinity

        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var maxLineWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if currentX > 0 &&
                currentX + size.width > maxWidth {

                maxLineWidth = max(
                    maxLineWidth,
                    currentX - horizontalSpacing
                )

                currentX = 0
                currentY += lineHeight + verticalSpacing
                lineHeight = 0
            }

            currentX += size.width + horizontalSpacing
            lineHeight = max(lineHeight, size.height)
        }

        maxLineWidth = max(
            maxLineWidth,
            currentX - horizontalSpacing
        )

        return CGSize(
            width: maxLineWidth,
            height: currentY + lineHeight
        )
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {

        guard !subviews.isEmpty else {
            return
        }

        var lines: [[(subview: LayoutSubview, size: CGSize)]] = [[]]
        var currentLineWidth: CGFloat = 0

        for subview in subviews {

            let size = subview.sizeThatFits(.unspecified)

            if currentLineWidth > 0 &&
                currentLineWidth + size.width > bounds.width {

                lines.append([])
                currentLineWidth = 0
            }

            lines[lines.count - 1].append((subview, size))

            currentLineWidth += size.width + horizontalSpacing
        }

        var currentY = bounds.minY

        for line in lines {

            let lineWidth = line.reduce(0) {
                $0 + $1.size.width
            } + CGFloat(max(0, line.count - 1)) * horizontalSpacing

            let lineHeight = line.map {
                $0.size.height
            }.max() ?? 0

            var currentX: CGFloat

            switch alignment {
            case .trailing:
                currentX = bounds.maxX - lineWidth

            case .center:
                currentX = bounds.minX + (bounds.width - lineWidth) / 2

            default:
                currentX = bounds.minX
            }

            for item in line {

                item.subview.place(
                    at: CGPoint(x: currentX, y: currentY),
                    proposal: .unspecified
                )

                currentX += item.size.width + horizontalSpacing
            }

            currentY += lineHeight + verticalSpacing
        }
    }
}

#Preview {
    @Previewable @State var selectedFormats: Set<MediaFormat> = [.dvd, .dvdr, .bluRay, .bluRay3D, .uhdBluRay, .video,]
    @Previewable @State var nonSelectedFormats: Set<MediaFormat> = []

    VStack {
        Text("Selected formats")
        FormatBadgePicker(formats: $selectedFormats)
        
        Divider()
        
        Text("Unselected formats")
        FormatBadgePicker(formats: $nonSelectedFormats)
    }
    .padding()
    .frame(maxWidth: .infinity, alignment: .leading)
}
