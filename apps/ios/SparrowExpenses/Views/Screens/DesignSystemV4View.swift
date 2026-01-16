//
//  DesignSystemV4View.swift
//  SparrowExpenses
//
//  Design System Showcase - Version 4
//  Refreshed V2 with Layered Tiles, Liquid Glass & Data Visualization
//

import SwiftUI
import Charts

// MARK: - V4 Design Tokens
struct DesignTokensV4 {

    // MARK: - Color Palette (Inherited from V2 with enhancements)
    struct Colors {
        // Primary Gradients (Dark Mode - Default)
        static let backgroundGradient = LinearGradient(
            colors: [
                Color(hex: "04163b") ?? .black,
                Color(hex: "102d6a") ?? .blue,
                Color(hex: "1c5bb7") ?? .blue,
                Color(hex: "3fd0ff") ?? .cyan
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        // Light Mode Gradient
        static let lightBackgroundGradient = LinearGradient(
            colors: [
                Color(hex: "fdf4ff") ?? .purple.opacity(0.1),
                Color(hex: "eff6ff") ?? .blue.opacity(0.1),
                Color(hex: "ecfeff") ?? .cyan.opacity(0.1)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        // Foreground Colors
        static let foregroundDark = Color(hex: "f6fbff") ?? .white
        static let foregroundLight = Color(hex: "1a1a2e") ?? .black
        static let mutedDark = Color(hex: "7dd3fc") ?? .gray
        static let mutedLight = Color(hex: "0284c7") ?? .blue

        // Theme-aware helpers
        static func foreground(_ isDark: Bool) -> Color {
            isDark ? foregroundDark : foregroundLight
        }

        static func muted(_ isDark: Bool) -> Color {
            isDark ? mutedDark : mutedLight
        }

        static func cardBackground(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.08) : Color(hex: "f1f5f9")?.opacity(0.85) ?? Color.black.opacity(0.05)
        }

        static func cardBorder(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.15) : Color(hex: "cbd5e1") ?? Color.black.opacity(0.1)
        }

        static func glassTint(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.05) : Color.white.opacity(0.6)
        }

        // Semantic Colors
        static let positive = Color(hex: "10b981") ?? .green
        static let negative = Color(hex: "f43f5e") ?? .red
        static let warning = Color(hex: "fbbf24") ?? .yellow
        static let info = Color(hex: "38bdf8") ?? .cyan
        static let secondary = Color(hex: "818cf8") ?? .indigo

        // Chart Colors
        static let chartPrimary = Color(hex: "38bdf8") ?? .cyan
        static let chartSecondary = Color(hex: "34d399") ?? .green
        static let chartAccent = Color(hex: "f87171") ?? .red
        static let chartRose = Color(hex: "ec4899") ?? .pink
        static let chartAmber = Color(hex: "fbbf24") ?? .yellow
        static let chartIndigo = Color(hex: "818cf8") ?? .indigo
        static let chartTeal = Color(hex: "14b8a6") ?? .teal

        // Panel Variants (V2 Gradients)
        enum TileVariant: String, CaseIterable {
            case glass = "Glass"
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
                case .glass:
                    return LinearGradient(
                        colors: [
                            Color.white.opacity(0.15),
                            Color.white.opacity(0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .graphite:
                    return LinearGradient(
                        colors: [
                            Color(hex: "050c1e")?.opacity(0.95) ?? .black,
                            Color(hex: "0f274e")?.opacity(0.75) ?? .blue
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .aurora:
                    return LinearGradient(
                        colors: [
                            Color(hex: "164e63")?.opacity(0.85) ?? .teal,
                            Color(hex: "6366f1")?.opacity(0.65) ?? .indigo
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .midnight:
                    return LinearGradient(
                        colors: [
                            Color(hex: "ff52a8")?.opacity(0.95) ?? .pink,
                            Color(hex: "14b8a6")?.opacity(0.75) ?? .teal
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .cobalt:
                    return LinearGradient(
                        colors: [
                            Color(hex: "0f76ff")?.opacity(0.75) ?? .blue,
                            Color(hex: "0ea5e9")?.opacity(0.5) ?? .cyan
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .sunset:
                    return LinearGradient(
                        colors: [
                            Color(hex: "f87171")?.opacity(0.8) ?? .red,
                            Color(hex: "ec4899")?.opacity(0.65) ?? .pink
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .rose:
                    return LinearGradient(
                        colors: [
                            Color(hex: "f472b6")?.opacity(0.85) ?? .pink,
                            Color(hex: "818cf8")?.opacity(0.6) ?? .indigo
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }

            var lightGradient: LinearGradient {
                switch self {
                case .glass:
                    return LinearGradient(
                        colors: [
                            Color.white.opacity(0.9),
                            Color.white.opacity(0.7)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .graphite:
                    return LinearGradient(
                        colors: [
                            Color(hex: "f8fafc") ?? .white,
                            Color(hex: "e2e8f0") ?? .gray.opacity(0.3)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .aurora:
                    return LinearGradient(
                        colors: [
                            Color(hex: "ccfbf1") ?? .teal.opacity(0.3),
                            Color(hex: "e0e7ff") ?? .indigo.opacity(0.3)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .midnight:
                    return LinearGradient(
                        colors: [
                            Color(hex: "fce7f3") ?? .pink.opacity(0.3),
                            Color(hex: "ccfbf1") ?? .teal.opacity(0.3)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .cobalt:
                    return LinearGradient(
                        colors: [
                            Color(hex: "dbeafe") ?? .blue.opacity(0.3),
                            Color(hex: "cffafe") ?? .cyan.opacity(0.3)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .sunset:
                    return LinearGradient(
                        colors: [
                            Color(hex: "fee2e2") ?? .red.opacity(0.3),
                            Color(hex: "fce7f3") ?? .pink.opacity(0.3)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .rose:
                    return LinearGradient(
                        colors: [
                            Color(hex: "fce7f3") ?? .pink.opacity(0.3),
                            Color(hex: "ede9fe") ?? .indigo.opacity(0.3)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }
        }
    }

    // MARK: - Typography (SF Pro Medium style)
    struct Typography {
        static let displayXL = Font.system(size: 56, weight: .medium, design: .rounded)
        static let displayLarge = Font.system(size: 42, weight: .medium, design: .rounded)
        static let displayMedium = Font.system(size: 32, weight: .medium, design: .rounded)
        static let h1 = Font.system(size: 28, weight: .semibold, design: .default)
        static let h2 = Font.system(size: 22, weight: .medium, design: .default)
        static let h3 = Font.system(size: 18, weight: .medium, design: .default)
        static let bodyLarge = Font.system(size: 17, weight: .regular, design: .default)
        static let body = Font.system(size: 15, weight: .regular, design: .default)
        static let bodySmall = Font.system(size: 13, weight: .regular, design: .default)
        static let label = Font.system(size: 11, weight: .medium, design: .default)
        static let labelSmall = Font.system(size: 10, weight: .medium, design: .default)
        static let micro = Font.system(size: 9, weight: .semibold, design: .default)
    }

    // MARK: - Spacing & Radius
    struct Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
        static let xxxl: CGFloat = 48
    }

    struct Radius {
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let full: CGFloat = 999
    }

    // MARK: - Layered Tile Depths
    struct Depth {
        static let level1: CGFloat = 4
        static let level2: CGFloat = 8
        static let level3: CGFloat = 16
        static let level4: CGFloat = 24
    }
}

// MARK: - Main V4 Design System View
struct DesignSystemV4View: View {
    @State private var selectedSection: SectionV4 = .overview
    @State private var isDarkMode: Bool = true

    enum SectionV4: String, CaseIterable {
        case overview = "Overview"
        case tiles = "Layered Tiles"
        case glass = "Liquid Glass"
        case charts = "Charts"
        case tables = "Tables"
        case components = "Components"
        case forms = "Forms"
    }

    var body: some View {
        ZStack {
            // Background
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
                Text("Design System")
                    .font(.headline)
                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
            }
            ToolbarItem(placement: .primaryAction) {
                ThemeToggleV4(isDarkMode: $isDarkMode)
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    // MARK: - Background
    private var backgroundView: some View {
        ZStack {
            (isDarkMode ? DesignTokensV4.Colors.backgroundGradient : DesignTokensV4.Colors.lightBackgroundGradient)
                .ignoresSafeArea()

            // Floating orbs for depth
            GeometryReader { geo in
                Circle()
                    .fill(DesignTokensV4.Colors.info.opacity(isDarkMode ? 0.15 : 0.1))
                    .frame(width: 300, height: 300)
                    .blur(radius: 80)
                    .offset(x: geo.size.width * 0.6, y: geo.size.height * 0.1)

                Circle()
                    .fill(DesignTokensV4.Colors.secondary.opacity(isDarkMode ? 0.12 : 0.08))
                    .frame(width: 250, height: 250)
                    .blur(radius: 60)
                    .offset(x: -50, y: geo.size.height * 0.5)

                Circle()
                    .fill(DesignTokensV4.Colors.chartRose.opacity(isDarkMode ? 0.1 : 0.06))
                    .frame(width: 200, height: 200)
                    .blur(radius: 50)
                    .offset(x: geo.size.width * 0.3, y: geo.size.height * 0.8)
            }
            .ignoresSafeArea()
        }
    }

    // MARK: - Header
    private var headerSection: some View {
        LayeredTileV4(variant: .graphite, depth: .level3, isDarkMode: isDarkMode) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SPARROW EXPENSES")
                        .font(DesignTokensV4.Typography.label)
                        .tracking(3)
                        .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                    Text("Design System")
                        .font(DesignTokensV4.Typography.h1)
                        .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("VERSION")
                        .font(DesignTokensV4.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                    Text("4.0")
                        .font(DesignTokensV4.Typography.displayMedium)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [DesignTokensV4.Colors.info, DesignTokensV4.Colors.secondary],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                }
            }

            HStack(spacing: 8) {
                FeatureBadgeV4(text: "Layered Tiles", icon: "square.3.layers.3d", color: .info, isDarkMode: isDarkMode)
                FeatureBadgeV4(text: "Liquid Glass", icon: "drop.fill", color: .secondary, isDarkMode: isDarkMode)
                FeatureBadgeV4(text: "Charts", icon: "chart.bar.fill", color: .positive, isDarkMode: isDarkMode)
                Spacer()
            }
        }
        .padding()
    }

    // MARK: - Section Tabs
    private var sectionTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SectionV4.allCases, id: \.self) { section in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedSection = section
                        }
                    } label: {
                        Text(section.rawValue)
                            .font(DesignTokensV4.Typography.label)
                            .tracking(1)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background {
                                if selectedSection == section {
                                    Capsule()
                                        .fill(DesignTokensV4.Colors.info)
                                } else {
                                    Capsule()
                                        .fill(isDarkMode ? .ultraThinMaterial : .regularMaterial)
                                }
                            }
                            .overlay(
                                Capsule()
                                    .stroke(
                                        selectedSection == section
                                            ? Color.clear
                                            : DesignTokensV4.Colors.cardBorder(isDarkMode),
                                        lineWidth: 1
                                    )
                            )
                            .foregroundStyle(
                                selectedSection == section
                                    ? .white
                                    : DesignTokensV4.Colors.foreground(isDarkMode)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom)
    }

    // MARK: - Content
    @ViewBuilder
    private var contentSection: some View {
        Group {
            switch selectedSection {
            case .overview:
                OverviewSectionV4(isDarkMode: isDarkMode)
            case .tiles:
                TilesSectionV4(isDarkMode: isDarkMode)
            case .glass:
                GlassSectionV4(isDarkMode: isDarkMode)
            case .charts:
                ChartsSectionV4(isDarkMode: isDarkMode)
            case .tables:
                TablesSectionV4(isDarkMode: isDarkMode)
            case .components:
                ComponentsSectionV4(isDarkMode: isDarkMode)
            case .forms:
                FormsSectionV4(isDarkMode: isDarkMode)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 40)
    }
}

// MARK: - Depth Level Enum (Top-level for ForEach compatibility)
enum TileDepthLevel: String, CaseIterable {
    case level1 = "Level 1"
    case level2 = "Level 2"
    case level3 = "Level 3"
    case level4 = "Level 4"

    var shadowRadius: CGFloat {
        switch self {
        case .level1: return 4
        case .level2: return 8
        case .level3: return 16
        case .level4: return 24
        }
    }

    var shadowY: CGFloat {
        switch self {
        case .level1: return 2
        case .level2: return 4
        case .level3: return 8
        case .level4: return 12
        }
    }

    func backgroundOpacity(isDark: Bool) -> Double {
        if isDark {
            switch self {
            case .level1: return 0.4
            case .level2: return 0.6
            case .level3: return 0.8
            case .level4: return 1.0
            }
        } else {
            // Light mode needs higher opacity since gradients are already light
            switch self {
            case .level1: return 0.7
            case .level2: return 0.85
            case .level3: return 0.95
            case .level4: return 1.0
            }
        }
    }

    func borderOpacity(isDark: Bool) -> Double {
        if isDark {
            switch self {
            case .level1: return 0.1
            case .level2: return 0.2
            case .level3: return 0.3
            case .level4: return 0.4
            }
        } else {
            switch self {
            case .level1: return 0.15
            case .level2: return 0.25
            case .level3: return 0.35
            case .level4: return 0.5
            }
        }
    }

    var description: String {
        switch self {
        case .level1: return "Subtle - 40% opacity"
        case .level2: return "Default - 60% opacity"
        case .level3: return "Elevated - 80% opacity"
        case .level4: return "Floating - 100% opacity"
        }
    }
}

// MARK: - Glass Intensity Enum (Top-level for ForEach compatibility)
enum GlassIntensityLevel: String, CaseIterable {
    case ultraThin = "Ultra Thin"
    case thin = "Thin"
    case regular = "Regular"
    case thick = "Thick"

    var description: String {
        switch self {
        case .ultraThin: return "Maximum transparency"
        case .thin: return "Subtle blur"
        case .regular: return "Balanced"
        case .thick: return "Maximum blur"
        }
    }
}

// MARK: - Layered Tile Component
struct LayeredTileV4<Content: View>: View {
    let variant: DesignTokensV4.Colors.TileVariant
    let depth: TileDepthLevel
    let isDarkMode: Bool
    @ViewBuilder let content: Content

    init(
        variant: DesignTokensV4.Colors.TileVariant = .graphite,
        depth: TileDepthLevel = .level2,
        isDarkMode: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        self.variant = variant
        self.depth = depth
        self.isDarkMode = isDarkMode
        self.content = content()
    }

    var body: some View {
        let bgOpacity = depth.backgroundOpacity(isDark: isDarkMode)
        let brdOpacity = depth.borderOpacity(isDark: isDarkMode)

        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                // Base gradient layer with depth-based opacity
                RoundedRectangle(cornerRadius: DesignTokensV4.Radius.lg)
                    .fill(variant.gradient(isDark: isDarkMode))
                    .opacity(bgOpacity)

                // Glass overlay for liquid effect
                if variant == .glass {
                    RoundedRectangle(cornerRadius: DesignTokensV4.Radius.lg)
                        .fill(isDarkMode ? .ultraThinMaterial : .regularMaterial)
                }

                // Inner glow with depth-based intensity
                RoundedRectangle(cornerRadius: DesignTokensV4.Radius.lg)
                    .fill(DesignTokensV4.Colors.glassTint(isDarkMode))
                    .opacity(bgOpacity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignTokensV4.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokensV4.Radius.lg)
                .stroke(
                    LinearGradient(
                        colors: isDarkMode
                            ? [Color.white.opacity(brdOpacity + 0.2), Color.white.opacity(brdOpacity * 0.5)]
                            : [Color.black.opacity(brdOpacity), Color.black.opacity(brdOpacity * 0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(
            color: isDarkMode ? .black.opacity(0.4 * bgOpacity) : .black.opacity(0.12 * bgOpacity),
            radius: depth.shadowRadius,
            x: 0,
            y: depth.shadowY
        )
    }
}

// MARK: - Liquid Glass Card Component
struct LiquidGlassCardV4<Content: View>: View {
    let isDarkMode: Bool
    let intensity: GlassIntensityLevel
    @ViewBuilder let content: Content

    init(
        isDarkMode: Bool = true,
        intensity: GlassIntensityLevel = .thin,
        @ViewBuilder content: () -> Content
    ) {
        self.isDarkMode = isDarkMode
        self.intensity = intensity
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: DesignTokensV4.Radius.lg)
                    .fill(isDarkMode ? .ultraThinMaterial : .regularMaterial)

                RoundedRectangle(cornerRadius: DesignTokensV4.Radius.lg)
                    .fill(
                        LinearGradient(
                            colors: isDarkMode
                                ? [Color.white.opacity(0.1), Color.white.opacity(0.02)]
                                : [Color.white.opacity(0.6), Color.white.opacity(0.3)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignTokensV4.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokensV4.Radius.lg)
                .stroke(
                    LinearGradient(
                        colors: isDarkMode
                            ? [Color.white.opacity(0.4), Color.white.opacity(0.1)]
                            : [Color.white.opacity(0.9), Color.black.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: isDarkMode ? .black.opacity(0.3) : .black.opacity(0.08), radius: 16, x: 0, y: 8)
    }
}

// MARK: - Theme Toggle V4
struct ThemeToggleV4: View {
    @Binding var isDarkMode: Bool

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                isDarkMode.toggle()
            }
        } label: {
            ZStack {
                Capsule()
                    .fill(isDarkMode ? .ultraThinMaterial : .regularMaterial)
                    .frame(width: 56, height: 30)
                    .overlay(
                        Capsule()
                            .stroke(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.4), Color.white.opacity(0.1)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )

                HStack {
                    if isDarkMode { Spacer() }

                    Circle()
                        .fill(
                            LinearGradient(
                                colors: isDarkMode
                                    ? [DesignTokensV4.Colors.secondary, DesignTokensV4.Colors.info]
                                    : [.orange, .yellow],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 24, height: 24)
                        .overlay {
                            Image(systemName: isDarkMode ? "moon.fill" : "sun.max.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .shadow(color: isDarkMode ? .indigo.opacity(0.6) : .orange.opacity(0.6), radius: 4)

                    if !isDarkMode { Spacer() }
                }
                .padding(.horizontal, 3)
                .frame(width: 56)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Feature Badge V4
struct FeatureBadgeV4: View {
    let text: String
    let icon: String
    let color: ColorType
    let isDarkMode: Bool

    enum ColorType {
        case info, secondary, positive, warning, negative

        var color: Color {
            switch self {
            case .info: return DesignTokensV4.Colors.info
            case .secondary: return DesignTokensV4.Colors.secondary
            case .positive: return DesignTokensV4.Colors.positive
            case .warning: return DesignTokensV4.Colors.warning
            case .negative: return DesignTokensV4.Colors.negative
            }
        }
    }

    var body: some View {
        Label(text, systemImage: icon)
            .font(DesignTokensV4.Typography.labelSmall)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.color.opacity(0.2), in: Capsule())
            .foregroundStyle(color.color)
    }
}

// MARK: - Section Header V4
struct SectionHeaderV4: View {
    let title: String
    let subtitle: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(DesignTokensV4.Typography.label)
                .tracking(2)
                .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

            Text(subtitle)
                .font(DesignTokensV4.Typography.h3)
                .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
        }
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
}

// MARK: - Overview Section V4
struct OverviewSectionV4: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV4(title: "Philosophy", subtitle: "Design Principles", isDarkMode: isDarkMode)

            // Stacked layered tiles showcasing depth
            ZStack {
                LayeredTileV4(variant: .cobalt, depth: .level1, isDarkMode: isDarkMode) {
                    Text("Layer 1")
                        .font(DesignTokensV4.Typography.label)
                        .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                }
                .offset(x: 30, y: 60)
                .opacity(0.6)

                LayeredTileV4(variant: .aurora, depth: .level2, isDarkMode: isDarkMode) {
                    Text("Layer 2")
                        .font(DesignTokensV4.Typography.label)
                        .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                }
                .offset(x: 15, y: 30)
                .opacity(0.8)

                LayeredTileV4(variant: .graphite, depth: .level3, isDarkMode: isDarkMode) {
                    HStack(spacing: 14) {
                        Image(systemName: "square.3.layers.3d.fill")
                            .font(.title)
                            .foregroundStyle(DesignTokensV4.Colors.info)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Layered Depth")
                                .font(DesignTokensV4.Typography.h3)
                                .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                            Text("Cards stack with progressive shadows creating visual hierarchy and depth perception.")
                                .font(DesignTokensV4.Typography.bodySmall)
                                .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                        }
                    }
                }
            }
            .frame(height: 150)
            .padding(.bottom, 20)

            // Principle cards
            VStack(spacing: 12) {
                PrincipleCardV4(
                    icon: "drop.fill",
                    title: "Liquid Glass",
                    description: "iOS materials with dynamic blur create fluid, translucent surfaces that respond to content behind them.",
                    color: DesignTokensV4.Colors.info,
                    isDarkMode: isDarkMode
                )

                PrincipleCardV4(
                    icon: "square.stack.3d.up.fill",
                    title: "Layered Tiles",
                    description: "Progressive depth through shadows and transforms. Each layer has purpose and hierarchy.",
                    color: DesignTokensV4.Colors.secondary,
                    isDarkMode: isDarkMode
                )

                PrincipleCardV4(
                    icon: "paintpalette.fill",
                    title: "V2 Gradients",
                    description: "Rich gradient panels inherited from V2 design system with dark-first approach.",
                    color: DesignTokensV4.Colors.chartRose,
                    isDarkMode: isDarkMode
                )

                PrincipleCardV4(
                    icon: "chart.bar.xaxis",
                    title: "Data Visualization",
                    description: "Beautiful charts and tables designed for financial data with semantic colors.",
                    color: DesignTokensV4.Colors.positive,
                    isDarkMode: isDarkMode
                )
            }

            SectionHeaderV4(title: "Brand", subtitle: "Visual Identity", isDarkMode: isDarkMode)

            LiquidGlassCardV4(isDarkMode: isDarkMode) {
                HStack(spacing: 16) {
                    // App Icon
                    RoundedRectangle(cornerRadius: 20)
                        .fill(
                            LinearGradient(
                                colors: [
                                    DesignTokensV4.Colors.info,
                                    DesignTokensV4.Colors.secondary
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 72, height: 72)
                        .overlay {
                            Image(systemName: "bird.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(.white)
                        }
                        .shadow(color: DesignTokensV4.Colors.info.opacity(0.5), radius: 10)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Sparrow")
                            .font(DesignTokensV4.Typography.h2)
                            .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                        Text("Personal Expense Tracker")
                            .font(DesignTokensV4.Typography.body)
                            .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                        Text("Track smarter. Spend wiser.")
                            .font(DesignTokensV4.Typography.bodySmall)
                            .italic()
                            .foregroundStyle(DesignTokensV4.Colors.info)
                    }
                }
            }
        }
    }
}

struct PrincipleCardV4: View {
    let icon: String
    let title: String
    let description: String
    let color: Color
    let isDarkMode: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 44, height: 44)
                .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(DesignTokensV4.Typography.h3)
                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                Text(description)
                    .font(DesignTokensV4.Typography.bodySmall)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DesignTokensV4.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DesignTokensV4.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }
}

// MARK: - Tiles Section V4
struct TilesSectionV4: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV4(title: "Depth Levels", subtitle: "Layered Tile System", isDarkMode: isDarkMode)

            VStack(spacing: 12) {
                ForEach(TileDepthLevel.allCases, id: \.self) { depth in
                    LayeredTileV4(variant: .graphite, depth: depth, isDarkMode: isDarkMode) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(depth.rawValue)
                                    .font(DesignTokensV4.Typography.h3)
                                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                                Text(depth.description)
                                    .font(DesignTokensV4.Typography.bodySmall)
                                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                            }

                            Spacer()

                            Text("depth: .\(depth.rawValue.lowercased().replacingOccurrences(of: " ", with: ""))")
                                .font(.system(size: 10, design: .monospaced))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(isDarkMode ? Color.black.opacity(0.3) : Color.black.opacity(0.1), in: Capsule())
                                .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                        }
                    }
                }
            }

            SectionHeaderV4(title: "Variants", subtitle: "Gradient Styles", isDarkMode: isDarkMode)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(DesignTokensV4.Colors.TileVariant.allCases, id: \.self) { variant in
                    LayeredTileV4(variant: variant, depth: .level2, isDarkMode: isDarkMode) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(variant.rawValue.uppercased())
                                .font(DesignTokensV4.Typography.label)
                                .tracking(2)
                                .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                            Text("Tile")
                                .font(DesignTokensV4.Typography.h3)
                                .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Glass Section V4
struct GlassSectionV4: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV4(title: "Materials", subtitle: "Liquid Glass Intensities", isDarkMode: isDarkMode)

            VStack(spacing: 12) {
                ForEach(GlassIntensityLevel.allCases, id: \.self) { intensity in
                    LiquidGlassCardV4(isDarkMode: isDarkMode, intensity: intensity) {
                        HStack {
                            Image(systemName: "drop.fill")
                                .font(.title2)
                                .foregroundStyle(DesignTokensV4.Colors.info)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(intensity.rawValue)
                                    .font(DesignTokensV4.Typography.h3)
                                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                                Text(intensity.description)
                                    .font(DesignTokensV4.Typography.bodySmall)
                                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                            }

                            Spacer()
                        }
                    }
                }
            }

            SectionHeaderV4(title: "Layered Glass", subtitle: "Stacked Transparency", isDarkMode: isDarkMode)

            ZStack {
                LiquidGlassCardV4(isDarkMode: isDarkMode, intensity: .ultraThin) {
                    HStack {
                        Circle()
                            .fill(DesignTokensV4.Colors.chartRose)
                            .frame(width: 40, height: 40)
                        Text("Background Layer")
                            .font(DesignTokensV4.Typography.body)
                            .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                        Spacer()
                    }
                }
                .offset(y: 80)

                LiquidGlassCardV4(isDarkMode: isDarkMode, intensity: .thin) {
                    HStack {
                        Circle()
                            .fill(DesignTokensV4.Colors.secondary)
                            .frame(width: 40, height: 40)
                        Text("Middle Layer")
                            .font(DesignTokensV4.Typography.body)
                            .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                        Spacer()
                    }
                }
                .offset(y: 40)

                LiquidGlassCardV4(isDarkMode: isDarkMode, intensity: .regular) {
                    HStack {
                        Circle()
                            .fill(DesignTokensV4.Colors.info)
                            .frame(width: 40, height: 40)
                        Text("Foreground Layer")
                            .font(DesignTokensV4.Typography.body)
                            .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                        Spacer()
                    }
                }
            }
            .frame(height: 200)
        }
    }
}

// MARK: - Chart Data Models
struct MonthlyExpense: Identifiable {
    let id = UUID()
    let month: String
    let amount: Double
}

struct CategoryExpense: Identifiable {
    let id = UUID()
    let category: String
    let amount: Double
    let color: Color
}

struct SparklineData: Identifiable {
    let id = UUID()
    let index: Int
    let value: Double
}

// MARK: - Charts Section V4
struct ChartsSectionV4: View {
    let isDarkMode: Bool

    // Sample data using proper models
    let monthlyData: [MonthlyExpense] = [
        MonthlyExpense(month: "Jan", amount: 1200),
        MonthlyExpense(month: "Feb", amount: 1450),
        MonthlyExpense(month: "Mar", amount: 980),
        MonthlyExpense(month: "Apr", amount: 1680),
        MonthlyExpense(month: "May", amount: 1320),
        MonthlyExpense(month: "Jun", amount: 1890)
    ]

    let categoryData: [CategoryExpense] = [
        CategoryExpense(category: "Food", amount: 450, color: Color(hex: "0c4a6e") ?? .blue),           // Navy
        CategoryExpense(category: "Transport", amount: 280, color: Color(hex: "0369a1") ?? .blue),      // Royal Blue
        CategoryExpense(category: "Shopping", amount: 520, color: Color(hex: "0ea5e9") ?? .cyan),       // Sky Blue
        CategoryExpense(category: "Bills", amount: 380, color: Color(hex: "38bdf8") ?? .cyan),          // Cyan
        CategoryExpense(category: "Health", amount: 190, color: Color(hex: "14b8a6") ?? .teal)          // Teal
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV4(title: "Swift Charts", subtitle: "Native Data Visualization", isDarkMode: isDarkMode)

            // Bar Chart
            LayeredTileV4(variant: .graphite, depth: .level3, isDarkMode: isDarkMode) {
                Text("MONTHLY EXPENSES")
                    .font(DesignTokensV4.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                BarChartV4(data: monthlyData, isDarkMode: isDarkMode)
                    .frame(height: 180)
            }

            // Line Chart with Area
            LayeredTileV4(variant: .graphite, depth: .level3, isDarkMode: isDarkMode) {
                Text("SPENDING TREND")
                    .font(DesignTokensV4.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                LineChartV4(data: monthlyData, isDarkMode: isDarkMode)
                    .frame(height: 180)
            }

            // Donut/Pie Chart
            LayeredTileV4(variant: .graphite, depth: .level3, isDarkMode: isDarkMode) {
                Text("CATEGORY BREAKDOWN")
                    .font(DesignTokensV4.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                HStack(spacing: 20) {
                    DonutChartV4(data: categoryData, isDarkMode: isDarkMode)
                        .frame(width: 140, height: 140)

                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(categoryData) { item in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(item.color)
                                    .frame(width: 10, height: 10)

                                Text(item.category)
                                    .font(DesignTokensV4.Typography.bodySmall)
                                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                                Spacer()

                                Text("$\(Int(item.amount))")
                                    .font(DesignTokensV4.Typography.bodySmall)
                                    .fontWeight(.medium)
                                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                            }
                        }
                    }
                }
            }

            // Mini Sparkline Cards with Swift Charts
            SectionHeaderV4(title: "Sparklines", subtitle: "Inline Trends", isDarkMode: isDarkMode)

            HStack(spacing: 12) {
                SparklineCardV4(
                    title: "Income",
                    value: "$5,200",
                    data: [3200, 4100, 3800, 4500, 5200].enumerated().map { SparklineData(index: $0.offset, value: $0.element) },
                    color: DesignTokensV4.Colors.positive,
                    trend: .up,
                    isDarkMode: isDarkMode
                )

                SparklineCardV4(
                    title: "Expenses",
                    value: "$2,450",
                    data: [1800, 2200, 1950, 2100, 2450].enumerated().map { SparklineData(index: $0.offset, value: $0.element) },
                    color: DesignTokensV4.Colors.negative,
                    trend: .up,
                    isDarkMode: isDarkMode
                )
            }

            // Progress Ring
            SectionHeaderV4(title: "Progress", subtitle: "Budget Indicators", isDarkMode: isDarkMode)

            HStack(spacing: 16) {
                ProgressRingV4(
                    progress: 0.72,
                    title: "Monthly",
                    value: "$2,160",
                    color: DesignTokensV4.Colors.info,
                    isDarkMode: isDarkMode
                )

                ProgressRingV4(
                    progress: 0.45,
                    title: "Savings",
                    value: "$1,350",
                    color: DesignTokensV4.Colors.positive,
                    isDarkMode: isDarkMode
                )

                ProgressRingV4(
                    progress: 0.88,
                    title: "Food",
                    value: "$440",
                    color: DesignTokensV4.Colors.warning,
                    isDarkMode: isDarkMode
                )
            }
        }
    }
}

// MARK: - Bar Chart V4 (Swift Charts with Gradient)
struct BarChartV4: View {
    let data: [MonthlyExpense]
    let isDarkMode: Bool

    var body: some View {
        Chart(data) { item in
            BarMark(
                x: .value("Month", item.month),
                y: .value("Amount", item.amount)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [
                        Color(hex: "38bdf8") ?? .cyan,
                        Color(hex: "a78bfa") ?? .purple
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .cornerRadius(6)
        }
        .chartXAxis {
            AxisMarks(values: .automatic) { _ in
                AxisValueLabel()
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                    .foregroundStyle(DesignTokensV4.Colors.cardBorder(isDarkMode).opacity(0.5))
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text("$\(Int(amount))")
                            .font(DesignTokensV4.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                    }
                }
            }
        }
    }
}

// MARK: - Line Chart V4 (Swift Charts with Gradient)
struct LineChartV4: View {
    let data: [MonthlyExpense]
    let isDarkMode: Bool

    var body: some View {
        Chart(data) { item in
            // Subtle gradient area fill
            AreaMark(
                x: .value("Month", item.month),
                y: .value("Amount", item.amount)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [
                        Color(hex: "ec4899")?.opacity(0.25) ?? .pink.opacity(0.25),
                        Color(hex: "a78bfa")?.opacity(0.1) ?? .purple.opacity(0.1),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .interpolationMethod(.catmullRom)

            // Gradient line
            LineMark(
                x: .value("Month", item.month),
                y: .value("Amount", item.amount)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [
                        Color(hex: "ec4899") ?? .pink,
                        Color(hex: "a78bfa") ?? .purple
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            .interpolationMethod(.catmullRom)

            // Points
            PointMark(
                x: .value("Month", item.month),
                y: .value("Amount", item.amount)
            )
            .foregroundStyle(Color(hex: "ec4899") ?? .pink)
            .symbolSize(40)
        }
        .chartXAxis {
            AxisMarks(values: .automatic) { _ in
                AxisValueLabel()
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                    .foregroundStyle(DesignTokensV4.Colors.cardBorder(isDarkMode).opacity(0.5))
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text("$\(Int(amount))")
                            .font(DesignTokensV4.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                    }
                }
            }
        }
    }
}

// MARK: - Donut Chart V4 (Swift Charts with Gradient)
struct DonutChartV4: View {
    let data: [CategoryExpense]
    let isDarkMode: Bool

    var total: Double {
        data.map { $0.amount }.reduce(0, +)
    }

    var body: some View {
        ZStack {
            // Subtle blur behind
            Chart(data) { item in
                SectorMark(
                    angle: .value("Amount", item.amount),
                    innerRadius: .ratio(0.55),
                    angularInset: 1.5
                )
                .foregroundStyle(item.color.opacity(0.6))
            }
            .blur(radius: 8)
            .opacity(0.3)

            // Main chart
            Chart(data) { item in
                SectorMark(
                    angle: .value("Amount", item.amount),
                    innerRadius: .ratio(0.55),
                    angularInset: 1.5
                )
                .foregroundStyle(item.color)
                .cornerRadius(4)
            }

            // Glass center
            Circle()
                .fill(isDarkMode ? .ultraThinMaterial : .thinMaterial)
                .frame(width: 70, height: 70)

            // Center text
            VStack(spacing: 2) {
                Text("$\(Int(total))")
                    .font(DesignTokensV4.Typography.h3)
                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                Text("Total")
                    .font(DesignTokensV4.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
            }
        }
    }
}

// MARK: - Sparkline Card V4 (Swift Charts with Gradient)
struct SparklineCardV4: View {
    let title: String
    let value: String
    let data: [SparklineData]
    let color: Color
    let trend: Trend
    let isDarkMode: Bool

    enum Trend {
        case up, down, neutral

        var icon: String {
            switch self {
            case .up: return "arrow.up.right"
            case .down: return "arrow.down.right"
            case .neutral: return "arrow.right"
            }
        }
    }

    var body: some View {
        LayeredTileV4(variant: .graphite, depth: .level2, isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(title.uppercased())
                        .font(DesignTokensV4.Typography.labelSmall)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                    Spacer()

                    Image(systemName: trend.icon)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(color)
                }

                Text(value)
                    .font(DesignTokensV4.Typography.h2)
                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                // Mini sparkline with subtle gradient
                Chart(data) { item in
                    AreaMark(
                        x: .value("Index", item.index),
                        y: .value("Value", item.value)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [color.opacity(0.2), color.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Index", item.index),
                        y: .value("Value", item.value)
                    )
                    .foregroundStyle(color)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.catmullRom)
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .frame(height: 30)
            }
        }
    }
}

// MARK: - Progress Ring V4
struct ProgressRingV4: View {
    let progress: Double
    let title: String
    let value: String
    let color: Color
    let isDarkMode: Bool

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                // Background ring
                Circle()
                    .stroke(DesignTokensV4.Colors.cardBorder(isDarkMode), lineWidth: 8)

                // Progress ring
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        color,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .shadow(color: color.opacity(0.4), radius: 4)

                // Percentage
                Text("\(Int(progress * 100))%")
                    .font(DesignTokensV4.Typography.label)
                    .fontWeight(.bold)
                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
            }
            .frame(width: 70, height: 70)

            Text(title)
                .font(DesignTokensV4.Typography.labelSmall)
                .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

            Text(value)
                .font(DesignTokensV4.Typography.bodySmall)
                .fontWeight(.semibold)
                .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Tables Section V4
struct TablesSectionV4: View {
    let isDarkMode: Bool

    let transactionData = [
        ("Grocery Store", "Food", -85.50, "Today"),
        ("Salary Deposit", "Income", 3200.00, "Yesterday"),
        ("Netflix", "Entertainment", -15.99, "Jan 12"),
        ("Gas Station", "Transport", -45.00, "Jan 11"),
        ("Freelance Work", "Income", 450.00, "Jan 10")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV4(title: "Data Display", subtitle: "Table Components", isDarkMode: isDarkMode)

            // Transaction List
            LayeredTileV4(variant: .graphite, depth: .level3, isDarkMode: isDarkMode) {
                Text("RECENT TRANSACTIONS")
                    .font(DesignTokensV4.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                VStack(spacing: 0) {
                    ForEach(transactionData.indices, id: \.self) { index in
                        let item = transactionData[index]
                        TransactionRowV4(
                            title: item.0,
                            category: item.1,
                            amount: item.2,
                            date: item.3,
                            isDarkMode: isDarkMode
                        )

                        if index < transactionData.count - 1 {
                            Divider()
                                .background(DesignTokensV4.Colors.cardBorder(isDarkMode))
                        }
                    }
                }
            }

            // Stats Table
            SectionHeaderV4(title: "Summary", subtitle: "Data Grid", isDarkMode: isDarkMode)

            LayeredTileV4(variant: .graphite, depth: .level3, isDarkMode: isDarkMode) {
                Text("MONTHLY SUMMARY")
                    .font(DesignTokensV4.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                // Header Row
                HStack {
                    Text("Category")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("Budget")
                        .frame(width: 70, alignment: .trailing)
                    Text("Spent")
                        .frame(width: 70, alignment: .trailing)
                    Text("Status")
                        .frame(width: 60, alignment: .center)
                }
                .font(DesignTokensV4.Typography.labelSmall)
                .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                .padding(.bottom, 8)

                Divider()
                    .background(DesignTokensV4.Colors.cardBorder(isDarkMode))

                // Data Rows
                VStack(spacing: 12) {
                    TableRowV4(category: "Food", budget: 500, spent: 450, isDarkMode: isDarkMode)
                    TableRowV4(category: "Transport", budget: 300, spent: 180, isDarkMode: isDarkMode)
                    TableRowV4(category: "Shopping", budget: 400, spent: 520, isDarkMode: isDarkMode)
                    TableRowV4(category: "Bills", budget: 600, spent: 580, isDarkMode: isDarkMode)
                }
            }

            // Comparison Cards
            SectionHeaderV4(title: "Comparison", subtitle: "Period Analysis", isDarkMode: isDarkMode)

            HStack(spacing: 12) {
                ComparisonCardV4(
                    period: "This Month",
                    amount: "$2,450",
                    change: "+12%",
                    isIncrease: true,
                    isDarkMode: isDarkMode
                )

                ComparisonCardV4(
                    period: "Last Month",
                    amount: "$2,180",
                    change: "-5%",
                    isIncrease: false,
                    isDarkMode: isDarkMode
                )
            }
        }
    }
}

struct TransactionRowV4: View {
    let title: String
    let category: String
    let amount: Double
    let date: String
    let isDarkMode: Bool

    var isIncome: Bool { amount > 0 }

    var categoryIcon: String {
        switch category {
        case "Food": return "fork.knife"
        case "Income": return "arrow.down.circle.fill"
        case "Entertainment": return "tv.fill"
        case "Transport": return "car.fill"
        default: return "tag.fill"
        }
    }

    var categoryColor: Color {
        switch category {
        case "Food": return DesignTokensV4.Colors.chartRose
        case "Income": return DesignTokensV4.Colors.positive
        case "Entertainment": return DesignTokensV4.Colors.secondary
        case "Transport": return DesignTokensV4.Colors.info
        default: return DesignTokensV4.Colors.chartAmber
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: categoryIcon)
                .font(.system(size: 16))
                .foregroundStyle(categoryColor)
                .frame(width: 36, height: 36)
                .background(categoryColor.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignTokensV4.Typography.body)
                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                Text(category)
                    .font(DesignTokensV4.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(isIncome ? "+$\(String(format: "%.2f", amount))" : "-$\(String(format: "%.2f", abs(amount)))")
                    .font(DesignTokensV4.Typography.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(isIncome ? DesignTokensV4.Colors.positive : DesignTokensV4.Colors.negative)

                Text(date)
                    .font(DesignTokensV4.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
            }
        }
        .padding(.vertical, 12)
    }
}

struct TableRowV4: View {
    let category: String
    let budget: Double
    let spent: Double
    let isDarkMode: Bool

    var percentage: Double { spent / budget }
    var isOverBudget: Bool { spent > budget }

    var statusColor: Color {
        if percentage > 1 { return DesignTokensV4.Colors.negative }
        if percentage > 0.8 { return DesignTokensV4.Colors.warning }
        return DesignTokensV4.Colors.positive
    }

    var body: some View {
        HStack {
            Text(category)
                .font(DesignTokensV4.Typography.body)
                .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                .frame(maxWidth: .infinity, alignment: .leading)

            Text("$\(Int(budget))")
                .font(DesignTokensV4.Typography.bodySmall)
                .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                .frame(width: 70, alignment: .trailing)

            Text("$\(Int(spent))")
                .font(DesignTokensV4.Typography.bodySmall)
                .fontWeight(.medium)
                .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                .frame(width: 70, alignment: .trailing)

            Circle()
                .fill(statusColor)
                .frame(width: 10, height: 10)
                .frame(width: 60)
        }
    }
}

struct ComparisonCardV4: View {
    let period: String
    let amount: String
    let change: String
    let isIncrease: Bool
    let isDarkMode: Bool

    var body: some View {
        LiquidGlassCardV4(isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 8) {
                Text(period.uppercased())
                    .font(DesignTokensV4.Typography.labelSmall)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                Text(amount)
                    .font(DesignTokensV4.Typography.h2)
                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                HStack(spacing: 4) {
                    Image(systemName: isIncrease ? "arrow.up.right" : "arrow.down.right")
                        .font(.system(size: 12, weight: .bold))

                    Text(change)
                        .font(DesignTokensV4.Typography.label)
                }
                .foregroundStyle(isIncrease ? DesignTokensV4.Colors.negative : DesignTokensV4.Colors.positive)
            }
        }
    }
}

// MARK: - Components Section V4
struct ComponentsSectionV4: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV4(title: "Metrics", subtitle: "Data Display Cards", isDarkMode: isDarkMode)

            HStack(spacing: 12) {
                MetricCardV4(
                    label: "TOTAL SPENT",
                    value: "$2,450",
                    icon: "arrow.down.right",
                    color: DesignTokensV4.Colors.negative,
                    isDarkMode: isDarkMode
                )

                MetricCardV4(
                    label: "INCOME",
                    value: "$5,200",
                    icon: "arrow.up.right",
                    color: DesignTokensV4.Colors.positive,
                    isDarkMode: isDarkMode
                )
            }

            SectionHeaderV4(title: "Buttons", subtitle: "Interactive Elements", isDarkMode: isDarkMode)

            LayeredTileV4(variant: .graphite, depth: .level2, isDarkMode: isDarkMode) {
                Text("PRIMARY ACTIONS")
                    .font(DesignTokensV4.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                HStack(spacing: 12) {
                    PrimaryButtonV4(title: "Add Expense", icon: "plus", isDarkMode: isDarkMode)
                    SecondaryButtonV4(title: "Export", icon: "square.and.arrow.up", isDarkMode: isDarkMode)
                }

                Text("STATUS BADGES")
                    .font(DesignTokensV4.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                    .padding(.top, 12)

                HStack(spacing: 8) {
                    StatusPillV4(text: "Complete", color: DesignTokensV4.Colors.positive, isDarkMode: isDarkMode)
                    StatusPillV4(text: "Pending", color: DesignTokensV4.Colors.warning, isDarkMode: isDarkMode)
                    StatusPillV4(text: "Failed", color: DesignTokensV4.Colors.negative, isDarkMode: isDarkMode)
                }
            }

            SectionHeaderV4(title: "Cards", subtitle: "Content Containers", isDarkMode: isDarkMode)

            // Notification Card
            LiquidGlassCardV4(isDarkMode: isDarkMode) {
                HStack(spacing: 12) {
                    Image(systemName: "bell.badge.fill")
                        .font(.title2)
                        .foregroundStyle(DesignTokensV4.Colors.warning)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Budget Alert")
                            .font(DesignTokensV4.Typography.h3)
                            .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                        Text("You've used 88% of your Food budget this month.")
                            .font(DesignTokensV4.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                    }

                    Spacer()
                }
            }
        }
    }
}

struct MetricCardV4: View {
    let label: String
    let value: String
    let icon: String
    let color: Color
    let isDarkMode: Bool

    var body: some View {
        LayeredTileV4(variant: .graphite, depth: .level2, isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(label)
                        .font(DesignTokensV4.Typography.labelSmall)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                    Spacer()

                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(color)
                        .frame(width: 32, height: 32)
                        .background(color.opacity(0.2), in: RoundedRectangle(cornerRadius: 10))
                }

                Text(value)
                    .font(DesignTokensV4.Typography.displayMedium)
                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
            }
        }
    }
}

struct PrimaryButtonV4: View {
    let title: String
    let icon: String
    let isDarkMode: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
            Text(title)
                .font(DesignTokensV4.Typography.label)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            LinearGradient(
                colors: [DesignTokensV4.Colors.info, DesignTokensV4.Colors.secondary],
                startPoint: .leading,
                endPoint: .trailing
            ),
            in: Capsule()
        )
        .foregroundStyle(.white)
        .shadow(color: DesignTokensV4.Colors.info.opacity(0.4), radius: 8, y: 4)
    }
}

struct SecondaryButtonV4: View {
    let title: String
    let icon: String
    let isDarkMode: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
            Text(title)
                .font(DesignTokensV4.Typography.label)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(isDarkMode ? .ultraThinMaterial : .regularMaterial, in: Capsule())
        .overlay(
            Capsule()
                .stroke(DesignTokensV4.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
        .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
    }
}

struct StatusPillV4: View {
    let text: String
    let color: Color
    let isDarkMode: Bool

    var body: some View {
        Text(text.uppercased())
            .font(DesignTokensV4.Typography.labelSmall)
            .tracking(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(color.opacity(0.2), in: Capsule())
            .foregroundStyle(color)
    }
}

// MARK: - Forms Section V4
struct FormsSectionV4: View {
    let isDarkMode: Bool
    @State private var textValue = ""
    @State private var amountValue = "125.00"
    @State private var toggleValue = true
    @State private var selectedCategory = "Food"

    let categories = ["Food", "Transport", "Shopping", "Bills", "Health", "Other"]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV4(title: "Inputs", subtitle: "Form Elements", isDarkMode: isDarkMode)

            LayeredTileV4(variant: .graphite, depth: .level2, isDarkMode: isDarkMode) {
                Text("TEXT FIELDS")
                    .font(DesignTokensV4.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                VStack(spacing: 16) {
                    // Standard Input
                    GlassTextFieldV4(
                        label: "EXPENSE TITLE",
                        placeholder: "Enter expense name",
                        text: $textValue,
                        isDarkMode: isDarkMode
                    )

                    // Amount Input
                    GlassAmountFieldV4(
                        label: "AMOUNT",
                        amount: $amountValue,
                        isDarkMode: isDarkMode
                    )

                    // Search Input
                    GlassSearchFieldV4(
                        placeholder: "Search expenses...",
                        text: $textValue,
                        isDarkMode: isDarkMode
                    )
                }
            }

            LayeredTileV4(variant: .graphite, depth: .level2, isDarkMode: isDarkMode) {
                Text("CONTROLS")
                    .font(DesignTokensV4.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                // Toggle
                HStack {
                    Text("Enable Notifications")
                        .font(DesignTokensV4.Typography.body)
                        .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                    Spacer()

                    Toggle("", isOn: $toggleValue)
                        .tint(DesignTokensV4.Colors.info)
                }
                .padding(14)
                .background(DesignTokensV4.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))

                // Category Selection
                Text("CATEGORY")
                    .font(DesignTokensV4.Typography.labelSmall)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                    .padding(.top, 8)

                FlowLayoutV4(spacing: 8) {
                    ForEach(categories, id: \.self) { category in
                        Button {
                            selectedCategory = category
                        } label: {
                            Text(category)
                                .font(DesignTokensV4.Typography.label)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background {
                                    if selectedCategory == category {
                                        Capsule()
                                            .fill(DesignTokensV4.Colors.info)
                                    } else {
                                        Capsule()
                                            .fill(isDarkMode ? .ultraThinMaterial : .regularMaterial)
                                    }
                                }
                                .overlay(
                                    Capsule()
                                        .stroke(
                                            selectedCategory == category
                                                ? Color.clear
                                                : DesignTokensV4.Colors.cardBorder(isDarkMode),
                                            lineWidth: 1
                                        )
                                )
                                .foregroundStyle(
                                    selectedCategory == category
                                        ? .white
                                        : DesignTokensV4.Colors.foreground(isDarkMode)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct GlassTextFieldV4: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(DesignTokensV4.Typography.labelSmall)
                .tracking(2)
                .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

            TextField(placeholder, text: $text)
                .padding(14)
                .background(isDarkMode ? .ultraThinMaterial : .regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(DesignTokensV4.Colors.cardBorder(isDarkMode), lineWidth: 1)
                )
                .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
        }
    }
}

struct GlassAmountFieldV4: View {
    let label: String
    @Binding var amount: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(DesignTokensV4.Typography.labelSmall)
                .tracking(2)
                .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

            HStack {
                Text("$")
                    .font(DesignTokensV4.Typography.h2)
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

                TextField("0.00", text: $amount)
                    .font(DesignTokensV4.Typography.h2)
                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
            }
            .padding(14)
            .background(isDarkMode ? .ultraThinMaterial : .regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(DesignTokensV4.Colors.cardBorder(isDarkMode), lineWidth: 1)
            )
        }
    }
}

struct GlassSearchFieldV4: View {
    let placeholder: String
    @Binding var text: String
    let isDarkMode: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))

            TextField(placeholder, text: $text)
                .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
        }
        .padding(14)
        .background(isDarkMode ? .ultraThinMaterial : .regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DesignTokensV4.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }
}

// MARK: - Flow Layout V4
struct FlowLayoutV4: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = flowResult(in: proposal.width ?? 0, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = flowResult(in: bounds.width, subviews: subviews)
        for (index, subview) in subviews.enumerated() {
            subview.place(
                at: CGPoint(x: bounds.minX + result.positions[index].x, y: bounds.minY + result.positions[index].y),
                proposal: .unspecified
            )
        }
    }

    private func flowResult(in maxWidth: CGFloat, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x)
        }

        return (CGSize(width: maxX, height: y + rowHeight), positions)
    }
}

// MARK: - Preview
#Preview {
    NavigationStack {
        DesignSystemV4View()
    }
}
