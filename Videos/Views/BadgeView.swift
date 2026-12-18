//
//  BadgeView.swift
//  Videos
//
//  Created by Abraham Friedman on 12/16/26.
//

import SwiftUI

struct BadgeView: View {
    enum Style {
        case neutral
        case good
        case bad
        case accent
        case format(MediaFormat)
        case custom(foreground: Color, background: Color)
    }

    let text: String
    var style: Style = .neutral

    init(text: String, style: Style = .neutral) {
        self.text = text
        self.style = style
    }

    /// Convenience initializer for MediaFormat badges
    init(format: MediaFormat) {
        self.text = format.displayName
        self.style = .format(format)
    }

    var body: some View {
        Text(text)
            .font(.caption2.bold())
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(backgroundColor, in: Capsule())
    }

    private var foregroundColor: Color {
        switch style {
        case .neutral:
            return .primary
        case .good:
            return .green
        case .bad:
            return .red
        case .accent:
            return .green  // Distinct from Blu-ray's blue
        case .format(let format):
            switch format {
            case .dvd:
                return .primary
            case .dvdr:
                return .white
            case .bluRay:
                return .blue
            case .bluRay3D:
                return .blue
            case .uhdBluRay:
                return Color(red: 0.95, green: 0.78, blue: 0.25)  // Rich gold text
            case .video:
                return .white
            }
        case .custom(let foreground, _):
            return foreground
        }
    }

    private var backgroundColor: Color {
        switch style {
        case .neutral:
            return Color(.quaternarySystemFill)
        case .good:
            return .green.opacity(0.15)
        case .bad:
            return .red.opacity(0.15)
        case .accent:
            return .green.opacity(0.15)
        case .format(let format):
            switch format {
            case .dvd:
                return Color(.quaternarySystemFill)
            case .dvdr:
                return Color(.gray)
            case .bluRay:
                return .blue.opacity(0.15)
            case .bluRay3D:
                return .blue.opacity(0.50)
            case .uhdBluRay:
                return Color(white: 0.12)  // Deep charcoal/black background
            case .video:
                return .gray
            }
        case .custom(_, let background):
            return background
        }
    }
}

#Preview {
    BadgeView(text: "DVD", style: .format(.dvd))
    BadgeView(text: "DVD", style: .format(.uhdBluRay))
    BadgeView(text: "DVD-R", style: .format(.dvdr))
    BadgeView(text: "Blu-Ray", style: .format(.bluRay))
    BadgeView(text: "Blu-Ray 3D", style: .format(.bluRay3D))
    BadgeView(text: "COMPLETE", style: .accent)
    BadgeView(text: "Neutral", style: .neutral)
    BadgeView(text: "Custom", style: .custom(foreground: .red, background: .yellow))
    BadgeView(text: "Video", style: .format(.video))
    BadgeView(text: "Good", style: .good)
    BadgeView(text: "Bad", style: .bad)
}
