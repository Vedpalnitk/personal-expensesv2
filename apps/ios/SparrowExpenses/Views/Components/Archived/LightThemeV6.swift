//
//  LightThemeV6.swift
//  SparrowExpenses
//
//  Archived light-mode tokens (not active).
//

import SwiftUI

enum LightThemeV6Archive {
    static let backgroundGradient = LinearGradient(
        colors: [
            Color(hex: "FDF3E8") ?? .white,
            Color(hex: "FFE6F3") ?? .pink,
            Color(hex: "E8F2FF") ?? .blue,
            Color(hex: "DFF9FF") ?? .cyan
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let foreground = Color(hex: "0B1C38") ?? .black
    static let muted = Color(hex: "243A63") ?? .blue
    static let cardBackground = Color.white.opacity(0.65)
    static let glassBorder = Color(hex: "0B1C38")?.opacity(0.18) ?? .black.opacity(0.18)
    static let glassShadow = Color(hex: "3C6EBE")?.opacity(0.25) ?? .blue.opacity(0.2)

    static let chartPalette: [Color] = [
        Color(hex: "2563EB") ?? .blue,
        Color(hex: "10B981") ?? .green,
        Color(hex: "EA580C") ?? .orange,
        Color(hex: "DB2777") ?? .pink,
        Color(hex: "D97706") ?? .orange,
        Color(hex: "4F46E5") ?? .indigo
    ]

    enum PanelVariant: String, CaseIterable {
        case graphite
        case aurora
        case midnight
        case cobalt
        case sunset
        case rose

        var gradient: LinearGradient {
            switch self {
            case .graphite:
                return LinearGradient(
                    colors: [
                        DesignTokensV6.Colors.rgba(208, 231, 255, 0.88),
                        DesignTokensV6.Colors.rgba(178, 206, 255, 0.74),
                        DesignTokensV6.Colors.rgba(158, 220, 255, 0.64)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .aurora:
                return LinearGradient(
                    colors: [
                        DesignTokensV6.Colors.rgba(255, 208, 226, 0.85),
                        DesignTokensV6.Colors.rgba(205, 223, 255, 0.7),
                        DesignTokensV6.Colors.rgba(185, 250, 255, 0.6)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .midnight:
                return LinearGradient(
                    colors: [
                        DesignTokensV6.Colors.rgba(255, 180, 220, 0.88),
                        DesignTokensV6.Colors.rgba(166, 199, 255, 0.74),
                        DesignTokensV6.Colors.rgba(136, 238, 226, 0.64)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .cobalt:
                return LinearGradient(
                    colors: [
                        DesignTokensV6.Colors.rgba(210, 235, 255, 0.88),
                        DesignTokensV6.Colors.rgba(182, 208, 255, 0.74),
                        DesignTokensV6.Colors.rgba(162, 225, 255, 0.64)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .sunset:
                return LinearGradient(
                    colors: [
                        DesignTokensV6.Colors.rgba(255, 216, 168, 0.88),
                        DesignTokensV6.Colors.rgba(255, 178, 140, 0.74),
                        DesignTokensV6.Colors.rgba(255, 142, 120, 0.64)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .rose:
                return LinearGradient(
                    colors: [
                        DesignTokensV6.Colors.rgba(190, 244, 236, 0.86),
                        DesignTokensV6.Colors.rgba(160, 229, 244, 0.72),
                        DesignTokensV6.Colors.rgba(140, 210, 255, 0.62)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
    }
}
