//
//  V6Theme.swift
//  SparrowExpenses
//

import SwiftUI

struct V6Background: View {
    let isDarkMode: Bool

    var body: some View {
        ZStack {
            DesignTokensV6.Colors.backgroundGradient(isDarkMode)
                .ignoresSafeArea()

            GeometryReader { geo in
                Circle()
                    .fill(Color.white.opacity(isDarkMode ? 0.12 : 0.4))
                    .frame(width: 260, height: 260)
                    .blur(radius: 50)
                    .offset(x: geo.size.width * 0.6, y: geo.size.height * 0.1)

                Circle()
                    .fill(Color(hex: "FFB45C")?.opacity(isDarkMode ? 0.22 : 0.5) ?? .orange.opacity(0.3))
                    .frame(width: 220, height: 220)
                    .blur(radius: 60)
                    .offset(x: -40, y: geo.size.height * 0.55)

                Circle()
                    .fill(Color(hex: "55ACFF")?.opacity(isDarkMode ? 0.2 : 0.4) ?? .blue.opacity(0.3))
                    .frame(width: 200, height: 200)
                    .blur(radius: 60)
                    .offset(x: geo.size.width * 0.3, y: geo.size.height * 0.8)
            }
            .ignoresSafeArea()
        }
    }
}

extension DesignTokensV6 {
    struct Accent {
        static func primary(_ isDark: Bool) -> Color {
            DesignTokensV6.Colors.chartPalette(isDark).first ?? DesignTokensV6.Colors.foreground(isDark)
        }

        static func secondary(_ isDark: Bool) -> Color {
            let palette = DesignTokensV6.Colors.chartPalette(isDark)
            return palette.count > 1 ? palette[1] : DesignTokensV6.Colors.muted(isDark)
        }
    }

    struct Status {
        static let positive = Color(hex: "34D399") ?? .green
        static let negative = Color(hex: "F87171") ?? .red
        static let warning = Color(hex: "FBBF24") ?? .yellow
    }
}
