//
//  DesignSystemV6View.swift
//  SparrowExpenses
//
//  Design System Showcase - Version 6
//  Inspired by the web platform glass panels and pastel gradients.
//

import SwiftUI
import Charts
import UIKit

// MARK: - V6 Design Tokens (Web Platform Inspired)
struct DesignTokensV6 {

    struct Colors {
        static let darkBackgroundGradient = LinearGradient(
            colors: [
                Color(hex: "03122C") ?? .black,
                Color(hex: "102D6A") ?? .blue,
                Color(hex: "1C5BB7") ?? .blue,
                Color(hex: "3FD0FF") ?? .cyan
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static let lightBackgroundGradient = LinearGradient(
            colors: [
                Color(hex: "FDF3E8") ?? .white,
                Color(hex: "FFE6F3") ?? .pink,
                Color(hex: "E8F2FF") ?? .blue,
                Color(hex: "DFF9FF") ?? .cyan
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static func backgroundGradient(_ isDark: Bool) -> LinearGradient {
            isDark ? darkBackgroundGradient : lightBackgroundGradient
        }

        static let foregroundDark = Color(hex: "F6FBFF") ?? .white
        static let foregroundLight = Color(hex: "0B1C38") ?? .black
        static let mutedDark = Color(hex: "B5C6FF") ?? .blue
        static let mutedLight = Color(hex: "243A63") ?? .blue

        static func foreground(_ isDark: Bool) -> Color {
            isDark ? foregroundDark : foregroundLight
        }

        static func muted(_ isDark: Bool) -> Color {
            isDark ? mutedDark : mutedLight
        }

        static func cardBackground(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.15) : Color.white.opacity(0.65)
        }

        static func glassBorder(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.35) : Color(hex: "0B1C38")?.opacity(0.18) ?? .black.opacity(0.18)
        }

        static func glassShadow(_ isDark: Bool) -> Color {
            isDark ? Color.black.opacity(0.4) : Color(hex: "3C6EBE")?.opacity(0.25) ?? .blue.opacity(0.2)
        }

        static func chartPalette(_ isDark: Bool) -> [Color] {
            if isDark {
                return [
                    Color(hex: "38BDF8") ?? .cyan,
                    Color(hex: "34D399") ?? .green,
                    Color(hex: "F87171") ?? .red,
                    Color(hex: "EC4899") ?? .pink,
                    Color(hex: "FBBF24") ?? .yellow,
                    Color(hex: "818CF8") ?? .indigo
                ]
            }
            return [
                Color(hex: "2563EB") ?? .blue,
                Color(hex: "10B981") ?? .green,
                Color(hex: "EA580C") ?? .orange,
                Color(hex: "DB2777") ?? .pink,
                Color(hex: "D97706") ?? .orange,
                Color(hex: "4F46E5") ?? .indigo
            ]
        }

        enum PanelVariant: String, CaseIterable {
            case graphite = "Graphite"
            case aurora = "Aurora"
            case midnight = "Midnight"
            case cobalt = "Cobalt"
            case sunset = "Sunset"
            case rose = "Rose"

            func gradient(isDark: Bool) -> LinearGradient {
                isDark ? darkGradient : lightGradient
            }

            var darkGradient: LinearGradient {
                switch self {
                case .graphite:
                    return LinearGradient(
                        colors: [
                            DesignTokensV6.Colors.rgba(5, 12, 30, 0.95),
                            DesignTokensV6.Colors.rgba(15, 39, 78, 0.75)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .aurora:
                    return LinearGradient(
                        colors: [
                            DesignTokensV6.Colors.rgba(22, 78, 99, 0.85),
                            DesignTokensV6.Colors.rgba(56, 189, 248, 0.55),
                            DesignTokensV6.Colors.rgba(99, 102, 241, 0.65)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .midnight:
                    return LinearGradient(
                        colors: [
                            DesignTokensV6.Colors.rgba(255, 82, 168, 0.95),
                            DesignTokensV6.Colors.rgba(108, 99, 255, 0.85),
                            DesignTokensV6.Colors.rgba(20, 184, 166, 0.75)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .cobalt:
                    return LinearGradient(
                        colors: [
                            DesignTokensV6.Colors.rgba(15, 118, 255, 0.75),
                            DesignTokensV6.Colors.rgba(59, 130, 246, 0.55),
                            DesignTokensV6.Colors.rgba(14, 165, 233, 0.5)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .sunset:
                    return LinearGradient(
                        colors: [
                            DesignTokensV6.Colors.rgba(248, 113, 113, 0.8),
                            DesignTokensV6.Colors.rgba(251, 146, 60, 0.7),
                            DesignTokensV6.Colors.rgba(236, 72, 153, 0.65)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .rose:
                    return LinearGradient(
                        colors: [
                            DesignTokensV6.Colors.rgba(244, 114, 182, 0.85),
                            DesignTokensV6.Colors.rgba(236, 72, 153, 0.65),
                            DesignTokensV6.Colors.rgba(129, 140, 248, 0.6)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }

            var lightGradient: LinearGradient {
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

        private static func rgba(_ r: Double, _ g: Double, _ b: Double, _ a: Double) -> Color {
            Color(red: r / 255, green: g / 255, blue: b / 255, opacity: a)
        }
    }

    struct Typography {
        static func custom(size: CGFloat, weight: Font.Weight = .light) -> Font {
            Font.system(size: size, weight: weight, design: .default)
        }

        static func uiFont(size: CGFloat, weight: UIFont.Weight = .light) -> UIFont {
            UIFont.systemFont(ofSize: size, weight: weight)
        }

        static let displayLarge = custom(size: 36, weight: .medium)
        static let h1 = custom(size: 30, weight: .medium)
        static let h2 = custom(size: 24, weight: .regular)
        static let body = custom(size: 17, weight: .light)
        static let bodySmall = custom(size: 15, weight: .light)
        static let label = custom(size: 13, weight: .regular)
        static let micro = custom(size: 11, weight: .regular)
        static let tabLabel = custom(size: 11, weight: .regular)
        static let title2 = custom(size: 24, weight: .regular)
        static let title3 = custom(size: 22, weight: .regular)
        static let headline = custom(size: 17, weight: .regular)
        static let subheadline = custom(size: 15, weight: .light)
        static let caption = custom(size: 13, weight: .light)
        static let caption2 = custom(size: 12, weight: .light)
    }

    struct Radius {
        static let sm: CGFloat = 12
        static let md: CGFloat = 18
        static let lg: CGFloat = 26
    }

    struct Spacing {
        static let xs: CGFloat = 6
        static let sm: CGFloat = 10
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
    }
}

// MARK: - Main V6 Design System View
struct DesignSystemV6View: View {
    @State private var selectedSection: SectionV6 = .overview
    @State private var isDarkMode: Bool = true

    enum SectionV6: String, CaseIterable {
        case overview = "Overview"
        case panels = "Panels"
        case components = "Components"
        case charts = "Charts"
        case forms = "Forms"
    }

    var body: some View {
        ZStack {
            backgroundView

            ScrollView {
                VStack(spacing: 0) {
                    headerSection
                    sectionTabs
                    contentSection
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Design System V6")
                    .font(DesignTokensV6.Typography.headline)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
            }
            ToolbarItem(placement: .primaryAction) {
                ThemeToggleV6(isDarkMode: $isDarkMode)
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    private var backgroundView: some View {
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

    private var headerSection: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .graphite) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("SPARROW WEB")
                        .font(DesignTokensV6.Typography.label)
                        .tracking(3)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                    Text("Web Platform")
                        .font(DesignTokensV6.Typography.h1)
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                    Text("Glass panels, neon charts, and soft gradients from the web experience.")
                        .font(DesignTokensV6.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("VERSION")
                        .font(DesignTokensV6.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                    Text("6.0")
                        .font(DesignTokensV6.Typography.displayLarge)
                        .foregroundStyle(
                            LinearGradient(
                                colors: DesignTokensV6.Colors.chartPalette(isDarkMode).prefix(2).map { $0 },
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                }
            }

            HStack(spacing: 10) {
                FeatureBadgeV6(text: "Glass Panels", icon: "square.on.square", isDarkMode: isDarkMode)
                FeatureBadgeV6(text: "Pastel Light", icon: "sun.max.fill", isDarkMode: isDarkMode)
                FeatureBadgeV6(text: "Neon Charts", icon: "chart.xyaxis.line", isDarkMode: isDarkMode)
                Spacer()
            }
        }
        .padding()
    }

    private var sectionTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SectionV6.allCases, id: \.self) { section in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedSection = section
                        }
                    } label: {
                        Text(section.rawValue)
                            .font(DesignTokensV6.Typography.label)
                            .tracking(1)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background {
                                Capsule()
                                    .fill(selectedSection == section ? Color.white.opacity(0.85) : Color.white.opacity(0.15))
                            }
                            .overlay(
                                Capsule()
                                    .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                            )
                            .foregroundStyle(
                                selectedSection == section
                                    ? DesignTokensV6.Colors.foregroundLight
                                    : DesignTokensV6.Colors.foreground(isDarkMode)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom)
    }

    @ViewBuilder
    private var contentSection: some View {
        switch selectedSection {
        case .overview:
            OverviewSectionV6(isDarkMode: isDarkMode)
        case .panels:
            PanelsSectionV6(isDarkMode: isDarkMode)
        case .components:
            ComponentsSectionV6(isDarkMode: isDarkMode)
        case .charts:
            ChartsSectionV6(isDarkMode: isDarkMode)
        case .forms:
            FormsSectionV6(isDarkMode: isDarkMode)
        }
    }
}

// MARK: - Reusable Elements
struct GlassPanelV6<Content: View>: View {
    let isDarkMode: Bool
    let variant: DesignTokensV6.Colors.PanelVariant?
    let content: Content

    init(isDarkMode: Bool, variant: DesignTokensV6.Colors.PanelVariant? = nil, @ViewBuilder content: () -> Content) {
        self.isDarkMode = isDarkMode
        self.variant = variant
        self.content = content()
    }

    var body: some View {
        content
            .padding(DesignTokensV6.Spacing.lg)
            .background(
                RoundedRectangle(cornerRadius: DesignTokensV6.Radius.lg)
                    .fill(AnyShapeStyle(variant?.gradient(isDark: isDarkMode) ?? LinearGradient(colors: [DesignTokensV6.Colors.cardBackground(isDarkMode)], startPoint: .top, endPoint: .bottom)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokensV6.Radius.lg)
                    .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
            )
            .shadow(color: DesignTokensV6.Colors.glassShadow(isDarkMode), radius: 18, x: 0, y: 12)
    }
}

struct FeatureBadgeV6: View {
    let text: String
    let icon: String
    let isDarkMode: Bool

    var body: some View {
        Label(text, systemImage: icon)
            .font(DesignTokensV6.Typography.label)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.white.opacity(isDarkMode ? 0.18 : 0.8), in: Capsule())
            .foregroundStyle(isDarkMode ? .white : DesignTokensV6.Colors.foregroundLight)
    }
}

struct ThemeToggleV6: View {
    @Binding var isDarkMode: Bool

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                isDarkMode.toggle()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill")
                Text(isDarkMode ? "Dark" : "Light")
                    .font(DesignTokensV6.Typography.caption)
                    .fontWeight(.light)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.white.opacity(isDarkMode ? 0.2 : 0.7), in: Capsule())
            .foregroundStyle(isDarkMode ? .white : DesignTokensV6.Colors.foregroundLight)
        }
    }
}

// MARK: - Sections
struct OverviewSectionV6: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(spacing: 16) {
            SectionHeaderV6(title: "Overview", subtitle: "Web-native gradients + glass panels", isDarkMode: isDarkMode)

            GlassPanelV6(isDarkMode: isDarkMode, variant: .aurora) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Design Principles")
                        .font(DesignTokensV6.Typography.h2)
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                    Text("Soft pastel atmospheres in light mode, neon glass in dark mode.")
                        .font(DesignTokensV6.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                    HStack(spacing: 12) {
                        OverviewMetricV6(title: "Surfaces", value: "Glass", isDarkMode: isDarkMode)
                        OverviewMetricV6(title: "Depth", value: "Layered", isDarkMode: isDarkMode)
                        OverviewMetricV6(title: "Accent", value: "Cyan", isDarkMode: isDarkMode)
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom, 16)
    }
}

struct OverviewMetricV6: View {
    let title: String
    let value: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(DesignTokensV6.Typography.label)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

            Text(value)
                .font(DesignTokensV6.Typography.h2)
                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct PanelsSectionV6: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(spacing: 16) {
            SectionHeaderV6(title: "Panels", subtitle: "Web platform glass gradients", isDarkMode: isDarkMode)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(DesignTokensV6.Colors.PanelVariant.allCases, id: \.self) { variant in
                    GlassPanelV6(isDarkMode: isDarkMode, variant: variant) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(variant.rawValue)
                                .font(DesignTokensV6.Typography.h2)
                                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                            Text("Glass panel")
                                .font(DesignTokensV6.Typography.bodySmall)
                                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        }
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom, 16)
    }
}

struct ComponentsSectionV6: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(spacing: 16) {
            SectionHeaderV6(title: "Components", subtitle: "Badges, buttons, and pills", isDarkMode: isDarkMode)

            GlassPanelV6(isDarkMode: isDarkMode) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Primary Actions")
                        .font(DesignTokensV6.Typography.h2)
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                    HStack(spacing: 12) {
                        ActionButtonV6(text: "Sync", icon: "arrow.triangle.2.circlepath", isPrimary: true, isDarkMode: isDarkMode)
                        ActionButtonV6(text: "Export", icon: "square.and.arrow.up", isPrimary: false, isDarkMode: isDarkMode)
                    }

                    HStack(spacing: 8) {
                        StatusPillV6(text: "On Track", color: DesignTokensV6.Colors.chartPalette(isDarkMode)[1], isDarkMode: isDarkMode)
                        StatusPillV6(text: "Alert", color: DesignTokensV6.Colors.chartPalette(isDarkMode)[2], isDarkMode: isDarkMode)
                        StatusPillV6(text: "Focus", color: DesignTokensV6.Colors.chartPalette(isDarkMode)[0], isDarkMode: isDarkMode)
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom, 16)
    }
}

struct ChartsSectionV6: View {
    let isDarkMode: Bool
    private let data = [
        ("Jan", 3.2),
        ("Feb", 4.4),
        ("Mar", 2.8),
        ("Apr", 5.1),
        ("May", 4.9)
    ]

    var body: some View {
        VStack(spacing: 16) {
            SectionHeaderV6(title: "Charts", subtitle: "Neon highlights and soft grids", isDarkMode: isDarkMode)

            GlassPanelV6(isDarkMode: isDarkMode) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Monthly Spend")
                        .font(DesignTokensV6.Typography.h2)
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                    Chart {
                        ForEach(data, id: \.0) { entry in
                            BarMark(
                                x: .value("Month", entry.0),
                                y: .value("Spend", entry.1)
                            )
                            .foregroundStyle(DesignTokensV6.Colors.chartPalette(isDarkMode)[0])
                            LineMark(
                                x: .value("Month", entry.0),
                                y: .value("Spend", entry.1)
                            )
                            .foregroundStyle(DesignTokensV6.Colors.chartPalette(isDarkMode)[4])
                            .interpolationMethod(.catmullRom)
                            .symbol(.circle)
                        }
                    }
                    .chartXAxis {
                        AxisMarks { _ in
                            AxisValueLabel()
                                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        }
                    }
                    .chartYAxis {
                        AxisMarks { _ in
                            AxisValueLabel()
                                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                            AxisGridLine()
                                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode).opacity(0.25))
                        }
                    }
                    .frame(height: 220)
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom, 16)
    }
}

struct FormsSectionV6: View {
    let isDarkMode: Bool
    @State private var name = ""
    @State private var amount = ""
    @State private var category = "Travel"

    var body: some View {
        VStack(spacing: 16) {
            SectionHeaderV6(title: "Forms", subtitle: "Soft inputs with glass highlights", isDarkMode: isDarkMode)

            GlassPanelV6(isDarkMode: isDarkMode) {
                VStack(alignment: .leading, spacing: 14) {
                    Text("New Expense")
                        .font(DesignTokensV6.Typography.h2)
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                    GlassTextFieldV6(title: "Vendor", text: $name, isDarkMode: isDarkMode)
                    GlassTextFieldV6(title: "Amount", text: $amount, isDarkMode: isDarkMode, keyboardType: .decimalPad)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Category")
                            .font(DesignTokensV6.Typography.label)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                        Picker("Category", selection: $category) {
                            Text("Travel").tag("Travel")
                            Text("Food").tag("Food")
                            Text("Supplies").tag("Supplies")
                        }
                        .pickerStyle(.segmented)
                    }

                    ActionButtonV6(text: "Save Expense", icon: "sparkles", isPrimary: true, isDarkMode: isDarkMode)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom, 16)
    }
}

// MARK: - UI Pieces
struct SectionHeaderV6: View {
    let title: String
    let subtitle: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(DesignTokensV6.Typography.h1)
                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
            Text(subtitle)
                .font(DesignTokensV6.Typography.bodySmall)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
        }
        .padding(.horizontal)
    }
}

struct ActionButtonV6: View {
    let text: String
    let icon: String
    let isPrimary: Bool
    let isDarkMode: Bool

    var body: some View {
        Label(text, systemImage: icon)
            .font(DesignTokensV6.Typography.body)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md)
                    .fill(isPrimary ? Color.white.opacity(0.9) : Color.white.opacity(0.2))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md)
                    .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
            )
            .foregroundStyle(isPrimary ? DesignTokensV6.Colors.foregroundLight : DesignTokensV6.Colors.foreground(isDarkMode))
    }
}

struct StatusPillV6: View {
    let text: String
    let color: Color
    let isDarkMode: Bool

    var body: some View {
        Text(text)
            .font(DesignTokensV6.Typography.label)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(color.opacity(isDarkMode ? 0.25 : 0.35), in: Capsule())
            .overlay(
                Capsule()
                    .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
            )
            .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
    }
}

struct GlassTextFieldV6: View {
    let title: String
    @Binding var text: String
    let isDarkMode: Bool
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(DesignTokensV6.Typography.label)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
            TextField("", text: $text)
                .keyboardType(keyboardType)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md)
                        .fill(Color.white.opacity(isDarkMode ? 0.12 : 0.7))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md)
                        .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                )
                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
        }
    }
}

#Preview {
    DesignSystemV6View()
}
