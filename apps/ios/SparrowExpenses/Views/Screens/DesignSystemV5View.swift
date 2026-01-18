//
//  DesignSystemV5View.swift
//  SparrowExpenses
//
//  Design System Showcase - Version 5
//  Inverted Theme: V4 Dark becomes Light, New Night Sky Dark Mode
//

import SwiftUI
import Charts

// MARK: - V5 Design Tokens
struct DesignTokensV5 {

    // MARK: - Color Palette
    struct Colors {
        // Light Mode Gradient (Previously V4 Dark - Blue Sky)
        static let lightBackgroundGradient = LinearGradient(
            colors: [
                Color(hex: "04163b") ?? .black,
                Color(hex: "102d6a") ?? .blue,
                Color(hex: "1c5bb7") ?? .blue,
                Color(hex: "3fd0ff") ?? .cyan
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        // Dark Mode Gradient (New Night Sky / Graphite)
        static let darkBackgroundGradient = LinearGradient(
            colors: [
                Color(hex: "0a0a0f") ?? .black,       // Deep black
                Color(hex: "0f1219") ?? .black,       // Charcoal
                Color(hex: "151a24") ?? .gray,        // Dark graphite
                Color(hex: "1a2130") ?? .gray         // Night blue hint
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        // Theme-aware background gradient
        static func backgroundGradient(_ isDark: Bool) -> LinearGradient {
            isDark ? darkBackgroundGradient : lightBackgroundGradient
        }

        // Foreground Colors
        static let foregroundPrimary = Color(hex: "f6fbff") ?? .white
        static let foregroundSecondary = Color(hex: "94a3b8") ?? .gray

        // Muted colors for each mode
        static let mutedLight = Color(hex: "7dd3fc") ?? .cyan     // Cyan for light mode (on blue bg)
        static let mutedDark = Color(hex: "64748b") ?? .gray      // Slate for dark mode

        // Theme-aware helpers
        static func foreground(_ isDark: Bool) -> Color {
            foregroundPrimary
        }

        static func muted(_ isDark: Bool) -> Color {
            isDark ? mutedDark : mutedLight
        }

        static func cardBackground(_ isDark: Bool) -> Color {
            isDark
                ? Color(hex: "1e293b")?.opacity(0.6) ?? Color.black.opacity(0.4)
                : Color.white.opacity(0.08)
        }

        static func cardBorder(_ isDark: Bool) -> Color {
            isDark
                ? Color(hex: "334155")?.opacity(0.5) ?? Color.white.opacity(0.1)
                : Color.white.opacity(0.15)
        }

        static func glassTint(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.02) : Color.white.opacity(0.05)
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

        // Panel Variants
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

            // Light mode gradients (on blue sky background - bluish, translucent feel)
            var lightGradient: LinearGradient {
                switch self {
                case .glass:
                    // Bluish frosted glass for light mode
                    return LinearGradient(
                        colors: [
                            Color(hex: "7dd3fc")?.opacity(0.25) ?? .cyan.opacity(0.25),
                            Color(hex: "38bdf8")?.opacity(0.12) ?? .cyan.opacity(0.12)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .graphite:
                    // Much lighter/transparent graphite for light mode
                    return LinearGradient(
                        colors: [
                            Color(hex: "1e3a5f")?.opacity(0.35) ?? .blue.opacity(0.35),
                            Color(hex: "0c4a6e")?.opacity(0.20) ?? .blue.opacity(0.20)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .aurora:
                    return LinearGradient(
                        colors: [
                            Color(hex: "14b8a6")?.opacity(0.45) ?? .teal.opacity(0.45),
                            Color(hex: "818cf8")?.opacity(0.35) ?? .indigo.opacity(0.35)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .midnight:
                    return LinearGradient(
                        colors: [
                            Color(hex: "ec4899")?.opacity(0.45) ?? .pink.opacity(0.45),
                            Color(hex: "14b8a6")?.opacity(0.35) ?? .teal.opacity(0.35)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .cobalt:
                    // Vibrant blue for content tiles in light mode
                    return LinearGradient(
                        colors: [
                            Color(hex: "0ea5e9")?.opacity(0.50) ?? .cyan.opacity(0.50),
                            Color(hex: "38bdf8")?.opacity(0.30) ?? .cyan.opacity(0.30)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .sunset:
                    return LinearGradient(
                        colors: [
                            Color(hex: "f87171")?.opacity(0.5) ?? .red.opacity(0.5),
                            Color(hex: "ec4899")?.opacity(0.35) ?? .pink.opacity(0.35)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .rose:
                    return LinearGradient(
                        colors: [
                            Color(hex: "f472b6")?.opacity(0.5) ?? .pink.opacity(0.5),
                            Color(hex: "a78bfa")?.opacity(0.35) ?? .purple.opacity(0.35)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }

            // Dark mode gradients (on night sky background - darker, more muted)
            var darkGradient: LinearGradient {
                switch self {
                case .glass:
                    return LinearGradient(
                        colors: [
                            Color.white.opacity(0.08),
                            Color.white.opacity(0.02)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .graphite:
                    return LinearGradient(
                        colors: [
                            Color(hex: "1e293b")?.opacity(0.9) ?? .black,
                            Color(hex: "0f172a")?.opacity(0.7) ?? .black
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .aurora:
                    return LinearGradient(
                        colors: [
                            Color(hex: "134e4a")?.opacity(0.7) ?? .teal,
                            Color(hex: "312e81")?.opacity(0.5) ?? .indigo
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .midnight:
                    return LinearGradient(
                        colors: [
                            Color(hex: "831843")?.opacity(0.7) ?? .pink,
                            Color(hex: "115e59")?.opacity(0.5) ?? .teal
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .cobalt:
                    return LinearGradient(
                        colors: [
                            Color(hex: "1e40af")?.opacity(0.6) ?? .blue,
                            Color(hex: "0369a1")?.opacity(0.4) ?? .cyan
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .sunset:
                    return LinearGradient(
                        colors: [
                            Color(hex: "991b1b")?.opacity(0.6) ?? .red,
                            Color(hex: "9d174d")?.opacity(0.5) ?? .pink
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .rose:
                    return LinearGradient(
                        colors: [
                            Color(hex: "9d174d")?.opacity(0.6) ?? .pink,
                            Color(hex: "4338ca")?.opacity(0.4) ?? .indigo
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

// MARK: - Main V5 Design System View
struct DesignSystemV5View: View {
    @State private var selectedSection: SectionV5 = .overview
    @State private var isDarkMode: Bool = false  // Default to light (blue sky)
    @Environment(\.colorScheme) private var systemColorScheme

    enum SectionV5: String, CaseIterable {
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
                Text("Design System V5")
                    .font(.headline)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
            }
            ToolbarItem(placement: .primaryAction) {
                ThemeToggleV5(isDarkMode: $isDarkMode)
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    // Theme-aware tile variant: glass for light (blue sky), graphite for dark (night sky)
    private var tileVariant: DesignTokensV5.Colors.TileVariant {
        isDarkMode ? .graphite : .cobalt
    }

    // MARK: - Background
    private var backgroundView: some View {
        ZStack {
            DesignTokensV5.Colors.backgroundGradient(isDarkMode)
                .ignoresSafeArea()

            // Floating orbs for depth
            GeometryReader { geo in
                if isDarkMode {
                    // Night sky stars effect
                    StarsBackgroundV5()
                        .opacity(0.6)
                } else {
                    // Blue sky floating orbs
                    Circle()
                        .fill(DesignTokensV5.Colors.info.opacity(0.15))
                        .frame(width: 300, height: 300)
                        .blur(radius: 80)
                        .offset(x: geo.size.width * 0.6, y: geo.size.height * 0.1)

                    Circle()
                        .fill(DesignTokensV5.Colors.secondary.opacity(0.12))
                        .frame(width: 250, height: 250)
                        .blur(radius: 60)
                        .offset(x: -50, y: geo.size.height * 0.5)

                    Circle()
                        .fill(DesignTokensV5.Colors.chartRose.opacity(0.1))
                        .frame(width: 200, height: 200)
                        .blur(radius: 50)
                        .offset(x: geo.size.width * 0.3, y: geo.size.height * 0.8)
                }
            }
            .ignoresSafeArea()
        }
    }

    // MARK: - Header
    private var headerSection: some View {
        LayeredTileV5(variant: tileVariant, depth: .level3, isDarkMode: isDarkMode) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SPARROW EXPENSES")
                        .font(DesignTokensV5.Typography.label)
                        .tracking(3)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                    Text("Design System")
                        .font(DesignTokensV5.Typography.h1)
                        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("VERSION")
                        .font(DesignTokensV5.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                    Text("5.0")
                        .font(DesignTokensV5.Typography.displayMedium)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [DesignTokensV5.Colors.info, DesignTokensV5.Colors.secondary],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                }
            }

            HStack(spacing: 8) {
                FeatureBadgeV5(text: "Day/Night", icon: "moon.stars.fill", color: .info, isDarkMode: isDarkMode)
                FeatureBadgeV5(text: "Glassmorphic", icon: "drop.fill", color: .secondary, isDarkMode: isDarkMode)
                FeatureBadgeV5(text: "Charts", icon: "chart.bar.fill", color: .positive, isDarkMode: isDarkMode)
                Spacer()
            }
        }
        .padding()
    }

    // MARK: - Section Tabs
    private var sectionTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SectionV5.allCases, id: \.self) { section in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedSection = section
                        }
                    } label: {
                        Text(section.rawValue)
                            .font(DesignTokensV5.Typography.label)
                            .tracking(1)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background {
                                if selectedSection == section {
                                    Capsule()
                                        .fill(DesignTokensV5.Colors.info)
                                } else {
                                    Capsule()
                                        .fill(.ultraThinMaterial)
                                }
                            }
                            .overlay(
                                Capsule()
                                    .stroke(
                                        selectedSection == section
                                            ? Color.clear
                                            : DesignTokensV5.Colors.cardBorder(isDarkMode),
                                        lineWidth: 1
                                    )
                            )
                            .foregroundStyle(
                                selectedSection == section
                                    ? .white
                                    : DesignTokensV5.Colors.foreground(isDarkMode)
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
                OverviewSectionV5(isDarkMode: isDarkMode)
            case .tiles:
                TilesSectionV5(isDarkMode: isDarkMode)
            case .glass:
                GlassSectionV5(isDarkMode: isDarkMode)
            case .charts:
                ChartsSectionV5(isDarkMode: isDarkMode)
            case .tables:
                TablesSectionV5(isDarkMode: isDarkMode)
            case .components:
                ComponentsSectionV5(isDarkMode: isDarkMode)
            case .forms:
                FormsSectionV5(isDarkMode: isDarkMode)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 40)
    }
}

// MARK: - Stars Background for Dark Mode
struct StarsBackgroundV5: View {
    var body: some View {
        Canvas { context, size in
            // Draw random stars
            let starCount = 80
            for i in 0..<starCount {
                let x = CGFloat.random(in: 0...size.width)
                let y = CGFloat.random(in: 0...size.height)
                let starSize = CGFloat.random(in: 0.5...2.0)
                let opacity = Double.random(in: 0.3...0.9)

                let rect = CGRect(x: x, y: y, width: starSize, height: starSize)
                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(Color.white.opacity(opacity))
                )

                // Add a subtle glow to some stars
                if i % 5 == 0 {
                    let glowRect = CGRect(x: x - 2, y: y - 2, width: starSize + 4, height: starSize + 4)
                    context.fill(
                        Path(ellipseIn: glowRect),
                        with: .color(Color.white.opacity(opacity * 0.2))
                    )
                }
            }
        }
    }
}

// MARK: - Depth Level Enum V5
enum TileDepthLevelV5: String, CaseIterable {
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
        switch self {
        case .level1: return 0.4
        case .level2: return 0.6
        case .level3: return 0.8
        case .level4: return 1.0
        }
    }

    func borderOpacity(isDark: Bool) -> Double {
        if isDark {
            switch self {
            case .level1: return 0.08
            case .level2: return 0.12
            case .level3: return 0.18
            case .level4: return 0.25
            }
        } else {
            switch self {
            case .level1: return 0.1
            case .level2: return 0.2
            case .level3: return 0.3
            case .level4: return 0.4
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

// MARK: - Glass Intensity Enum V5
enum GlassIntensityLevelV5: String, CaseIterable {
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

    // Background opacity for dark mode
    var backgroundOpacityDark: (top: Double, bottom: Double) {
        switch self {
        case .ultraThin: return (0.03, 0.01)
        case .thin: return (0.06, 0.02)
        case .regular: return (0.12, 0.04)
        case .thick: return (0.20, 0.08)
        }
    }

    // Background opacity for light mode
    var backgroundOpacityLight: (top: Double, bottom: Double) {
        switch self {
        case .ultraThin: return (0.08, 0.02)
        case .thin: return (0.12, 0.04)
        case .regular: return (0.20, 0.08)
        case .thick: return (0.35, 0.15)
        }
    }

    // Border opacity
    var borderOpacity: (top: Double, bottom: Double) {
        switch self {
        case .ultraThin: return (0.15, 0.03)
        case .thin: return (0.25, 0.08)
        case .regular: return (0.40, 0.12)
        case .thick: return (0.55, 0.20)
        }
    }

    // Shadow properties
    var shadowRadius: CGFloat {
        switch self {
        case .ultraThin: return 8
        case .thin: return 12
        case .regular: return 16
        case .thick: return 24
        }
    }

    var shadowOpacity: Double {
        switch self {
        case .ultraThin: return 0.15
        case .thin: return 0.25
        case .regular: return 0.35
        case .thick: return 0.45
        }
    }

    // Blur radius for inner content (simulated)
    var blurEffect: CGFloat {
        switch self {
        case .ultraThin: return 0
        case .thin: return 0
        case .regular: return 0
        case .thick: return 1
        }
    }
}

// MARK: - Layered Tile Component V5
struct LayeredTileV5<Content: View>: View {
    let variant: DesignTokensV5.Colors.TileVariant
    let depth: TileDepthLevelV5
    let isDarkMode: Bool
    @ViewBuilder let content: Content

    init(
        variant: DesignTokensV5.Colors.TileVariant = .graphite,
        depth: TileDepthLevelV5 = .level2,
        isDarkMode: Bool = false,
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
                RoundedRectangle(cornerRadius: DesignTokensV5.Radius.lg)
                    .fill(variant.gradient(isDark: isDarkMode))
                    .opacity(bgOpacity)

                if !isDarkMode {
                    DotGridBackground(color: Color.white.opacity(0.25), dotSize: 2, spacing: 12)
                        .blendMode(.softLight)
                        .opacity(0.5)
                        .clipShape(RoundedRectangle(cornerRadius: DesignTokensV5.Radius.lg))
                }

                // Glass overlay for liquid effect
                if variant == .glass {
                    RoundedRectangle(cornerRadius: DesignTokensV5.Radius.lg)
                        .fill(.ultraThinMaterial)
                }

                // Inner glow with depth-based intensity
                RoundedRectangle(cornerRadius: DesignTokensV5.Radius.lg)
                    .fill(DesignTokensV5.Colors.glassTint(isDarkMode))
                    .opacity(bgOpacity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignTokensV5.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokensV5.Radius.lg)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(brdOpacity + 0.15), Color.white.opacity(brdOpacity * 0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(
            color: .black.opacity(isDarkMode ? 0.5 * bgOpacity : 0.4 * bgOpacity),
            radius: depth.shadowRadius,
            x: 0,
            y: depth.shadowY
        )
    }
}

struct DotGridBackground: View {
    let color: Color
    let dotSize: CGFloat
    let spacing: CGFloat

    var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                let dot = Path(ellipseIn: CGRect(origin: .zero, size: CGSize(width: dotSize, height: dotSize)))
                var x: CGFloat = 0
                while x <= size.width {
                    var y: CGFloat = 0
                    while y <= size.height {
                        context.fill(dot.applying(CGAffineTransform(translationX: x, y: y)), with: .color(color))
                        y += spacing
                    }
                    x += spacing
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

// MARK: - Liquid Glass Card Component V5
struct LiquidGlassCardV5<Content: View>: View {
    let isDarkMode: Bool
    let intensity: GlassIntensityLevelV5
    @ViewBuilder let content: Content

    init(
        isDarkMode: Bool = false,
        intensity: GlassIntensityLevelV5 = .thin,
        @ViewBuilder content: () -> Content
    ) {
        self.isDarkMode = isDarkMode
        self.intensity = intensity
        self.content = content()
    }

    private var bgOpacity: (top: Double, bottom: Double) {
        isDarkMode ? intensity.backgroundOpacityDark : intensity.backgroundOpacityLight
    }

    private var material: Material {
        switch intensity {
        case .ultraThin: return .ultraThinMaterial
        case .thin: return .thinMaterial
        case .regular: return .regularMaterial
        case .thick: return .thickMaterial
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                // Base material layer - varies by intensity
                RoundedRectangle(cornerRadius: DesignTokensV5.Radius.lg)
                    .fill(material)

                // Gradient overlay for glass effect - varies by intensity
                RoundedRectangle(cornerRadius: DesignTokensV5.Radius.lg)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(bgOpacity.top),
                                Color.white.opacity(bgOpacity.bottom)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignTokensV5.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokensV5.Radius.lg)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(intensity.borderOpacity.top),
                            Color.white.opacity(intensity.borderOpacity.bottom)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: intensity == .thick ? 1.5 : 1
                )
        )
        .shadow(
            color: .black.opacity(intensity.shadowOpacity),
            radius: intensity.shadowRadius,
            x: 0,
            y: intensity.shadowRadius / 2
        )
    }
}

// MARK: - Theme Toggle V5
struct ThemeToggleV5: View {
    @Binding var isDarkMode: Bool

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                isDarkMode.toggle()
            }
        } label: {
            ZStack {
                Capsule()
                    .fill(.ultraThinMaterial)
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
                                    ? [Color(hex: "334155") ?? .gray, Color(hex: "1e293b") ?? .black]
                                    : [DesignTokensV5.Colors.info, DesignTokensV5.Colors.secondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 24, height: 24)
                        .overlay {
                            Image(systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .shadow(color: isDarkMode ? .black.opacity(0.5) : DesignTokensV5.Colors.info.opacity(0.6), radius: 4)

                    if !isDarkMode { Spacer() }
                }
                .padding(.horizontal, 3)
                .frame(width: 56)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Feature Badge V5
struct FeatureBadgeV5: View {
    let text: String
    let icon: String
    let color: ColorTypeV5
    let isDarkMode: Bool

    enum ColorTypeV5 {
        case info, secondary, positive, warning, negative

        var color: Color {
            switch self {
            case .info: return DesignTokensV5.Colors.info
            case .secondary: return DesignTokensV5.Colors.secondary
            case .positive: return DesignTokensV5.Colors.positive
            case .warning: return DesignTokensV5.Colors.warning
            case .negative: return DesignTokensV5.Colors.negative
            }
        }
    }

    var body: some View {
        Label(text, systemImage: icon)
            .font(DesignTokensV5.Typography.labelSmall)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.color.opacity(isDarkMode ? 0.3 : 0.2), in: Capsule())
            .foregroundStyle(color.color)
    }
}

// MARK: - Section Header V5
struct SectionHeaderV5: View {
    let title: String
    let subtitle: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(DesignTokensV5.Typography.label)
                .tracking(2)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            Text(subtitle)
                .font(DesignTokensV5.Typography.h3)
                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
        }
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
}

// MARK: - Overview Section V5
struct OverviewSectionV5: View {
    let isDarkMode: Bool

    private var tileVariant: DesignTokensV5.Colors.TileVariant {
        isDarkMode ? .graphite : .cobalt
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV5(title: "Philosophy", subtitle: "Design Principles", isDarkMode: isDarkMode)

            // Theme showcase card
            LayeredTileV5(variant: tileVariant, depth: .level3, isDarkMode: isDarkMode) {
                HStack(spacing: 14) {
                    Image(systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill")
                        .font(.title)
                        .foregroundStyle(isDarkMode ? DesignTokensV5.Colors.secondary : DesignTokensV5.Colors.info)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(isDarkMode ? "Night Mode" : "Day Mode")
                            .font(DesignTokensV5.Typography.h3)
                            .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                        Text(isDarkMode
                             ? "Deep graphite with subtle stars, perfect for nighttime use."
                             : "Blue sky gradient, bright and vibrant for daytime productivity.")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }
                }
            }

            // Principle cards
            VStack(spacing: 12) {
                PrincipleCardV5(
                    icon: "sun.horizon.fill",
                    title: "Day & Night",
                    description: "Blue sky light mode transforms to deep night sky dark mode, inspired by Apple Weather.",
                    color: DesignTokensV5.Colors.info,
                    isDarkMode: isDarkMode
                )

                PrincipleCardV5(
                    icon: "drop.fill",
                    title: "Liquid Glass",
                    description: "iOS materials with dynamic blur create fluid, translucent surfaces.",
                    color: DesignTokensV5.Colors.secondary,
                    isDarkMode: isDarkMode
                )

                PrincipleCardV5(
                    icon: "square.stack.3d.up.fill",
                    title: "Layered Tiles",
                    description: "Progressive depth through shadows and transforms for visual hierarchy.",
                    color: DesignTokensV5.Colors.chartRose,
                    isDarkMode: isDarkMode
                )

                PrincipleCardV5(
                    icon: "chart.bar.xaxis",
                    title: "Data Visualization",
                    description: "Beautiful charts designed for financial data with semantic colors.",
                    color: DesignTokensV5.Colors.positive,
                    isDarkMode: isDarkMode
                )
            }

            SectionHeaderV5(title: "Brand", subtitle: "Visual Identity", isDarkMode: isDarkMode)

            LiquidGlassCardV5(isDarkMode: isDarkMode) {
                HStack(spacing: 16) {
                    // App Icon
                    RoundedRectangle(cornerRadius: 20)
                        .fill(
                            LinearGradient(
                                colors: [
                                    DesignTokensV5.Colors.info,
                                    DesignTokensV5.Colors.secondary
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
                        .shadow(color: DesignTokensV5.Colors.info.opacity(0.5), radius: 10)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Sparrow")
                            .font(DesignTokensV5.Typography.h2)
                            .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                        Text("Personal Expense Tracker")
                            .font(DesignTokensV5.Typography.body)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                        Text("Track smarter. Spend wiser.")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .italic()
                            .foregroundStyle(DesignTokensV5.Colors.info)
                    }
                }
            }
        }
    }
}

struct PrincipleCardV5: View {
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
                .background(color.opacity(isDarkMode ? 0.2 : 0.15), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(DesignTokensV5.Typography.h3)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                Text(description)
                    .font(DesignTokensV5.Typography.bodySmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }
}

// MARK: - Tiles Section V5
struct TilesSectionV5: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV5(title: "Depth Levels", subtitle: "Layered Tile System", isDarkMode: isDarkMode)

            VStack(spacing: 12) {
                ForEach(TileDepthLevelV5.allCases, id: \.self) { depth in
                    LayeredTileV5(variant: .graphite, depth: depth, isDarkMode: isDarkMode) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(depth.rawValue)
                                    .font(DesignTokensV5.Typography.h3)
                                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                                Text(depth.description)
                                    .font(DesignTokensV5.Typography.bodySmall)
                                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                            }

                            Spacer()

                            Text("depth: .\(depth.rawValue.lowercased().replacingOccurrences(of: " ", with: ""))")
                                .font(.system(size: 10, design: .monospaced))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.black.opacity(isDarkMode ? 0.4 : 0.3), in: Capsule())
                                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                        }
                    }
                }
            }

            SectionHeaderV5(title: "Variants", subtitle: "Gradient Styles", isDarkMode: isDarkMode)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(DesignTokensV5.Colors.TileVariant.allCases, id: \.self) { variant in
                    LayeredTileV5(variant: variant, depth: .level2, isDarkMode: isDarkMode) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(variant.rawValue.uppercased())
                                .font(DesignTokensV5.Typography.label)
                                .tracking(2)
                                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                            Text("Tile")
                                .font(DesignTokensV5.Typography.h3)
                                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Glass Section V5
struct GlassSectionV5: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV5(title: "Materials", subtitle: "Liquid Glass Intensities", isDarkMode: isDarkMode)

            VStack(spacing: 12) {
                ForEach(GlassIntensityLevelV5.allCases, id: \.self) { intensity in
                    LiquidGlassCardV5(isDarkMode: isDarkMode, intensity: intensity) {
                        HStack {
                            Image(systemName: "drop.fill")
                                .font(.title2)
                                .foregroundStyle(DesignTokensV5.Colors.info)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(intensity.rawValue)
                                    .font(DesignTokensV5.Typography.h3)
                                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                                Text(intensity.description)
                                    .font(DesignTokensV5.Typography.bodySmall)
                                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                            }

                            Spacer()
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Charts Section V5
struct ChartsSectionV5: View {
    let isDarkMode: Bool

    let monthlyData: [MonthlyExpense] = [
        MonthlyExpense(month: "Jan", amount: 1200),
        MonthlyExpense(month: "Feb", amount: 1450),
        MonthlyExpense(month: "Mar", amount: 980),
        MonthlyExpense(month: "Apr", amount: 1680),
        MonthlyExpense(month: "May", amount: 1320),
        MonthlyExpense(month: "Jun", amount: 1890)
    ]

    let categoryData: [CategoryExpense] = [
        CategoryExpense(category: "Food", amount: 450, color: Color(hex: "0c4a6e") ?? .blue),
        CategoryExpense(category: "Transport", amount: 280, color: Color(hex: "0369a1") ?? .blue),
        CategoryExpense(category: "Shopping", amount: 520, color: Color(hex: "0ea5e9") ?? .cyan),
        CategoryExpense(category: "Bills", amount: 380, color: Color(hex: "38bdf8") ?? .cyan),
        CategoryExpense(category: "Health", amount: 190, color: Color(hex: "14b8a6") ?? .teal)
    ]

    // Use glass tiles for light mode (blue sky), graphite for dark mode (night sky)
    private var chartTileVariant: DesignTokensV5.Colors.TileVariant {
        isDarkMode ? .graphite : .cobalt
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV5(title: "Swift Charts", subtitle: "Native Data Visualization", isDarkMode: isDarkMode)

            // Bar Chart
            LayeredTileV5(variant: chartTileVariant, depth: .level3, isDarkMode: isDarkMode) {
                Text("MONTHLY EXPENSES")
                    .font(DesignTokensV5.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                BarChartV5(data: monthlyData, isDarkMode: isDarkMode)
                    .frame(height: 180)
            }

            // Line Chart
            LayeredTileV5(variant: chartTileVariant, depth: .level3, isDarkMode: isDarkMode) {
                Text("SPENDING TREND")
                    .font(DesignTokensV5.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                LineChartV5(data: monthlyData, isDarkMode: isDarkMode)
                    .frame(height: 180)
            }

            // Donut Chart
            LayeredTileV5(variant: chartTileVariant, depth: .level3, isDarkMode: isDarkMode) {
                Text("CATEGORY BREAKDOWN")
                    .font(DesignTokensV5.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                HStack(spacing: 20) {
                    DonutChartV5(data: categoryData, isDarkMode: isDarkMode)
                        .frame(width: 140, height: 140)

                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(categoryData) { item in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(item.color)
                                    .frame(width: 10, height: 10)

                                Text(item.category)
                                    .font(DesignTokensV5.Typography.bodySmall)
                                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                                Spacer()

                                Text("$\(Int(item.amount))")
                                    .font(DesignTokensV5.Typography.bodySmall)
                                    .fontWeight(.medium)
                                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                            }
                        }
                    }
                }
            }

            // Progress Rings
            SectionHeaderV5(title: "Progress", subtitle: "Budget Indicators", isDarkMode: isDarkMode)

            HStack(spacing: 16) {
                ProgressRingV5(
                    progress: 0.72,
                    title: "Monthly",
                    value: "$2,160",
                    color: DesignTokensV5.Colors.info,
                    isDarkMode: isDarkMode
                )

                ProgressRingV5(
                    progress: 0.45,
                    title: "Savings",
                    value: "$1,350",
                    color: DesignTokensV5.Colors.positive,
                    isDarkMode: isDarkMode
                )

                ProgressRingV5(
                    progress: 0.88,
                    title: "Food",
                    value: "$440",
                    color: DesignTokensV5.Colors.warning,
                    isDarkMode: isDarkMode
                )
            }
        }
    }
}

// MARK: - Bar Chart V5
struct BarChartV5: View {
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
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                    .foregroundStyle(DesignTokensV5.Colors.cardBorder(isDarkMode).opacity(0.5))
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text("$\(Int(amount))")
                            .font(DesignTokensV5.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }
                }
            }
        }
    }
}

// MARK: - Line Chart V5
struct LineChartV5: View {
    let data: [MonthlyExpense]
    let isDarkMode: Bool

    var body: some View {
        Chart(data) { item in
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
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                    .foregroundStyle(DesignTokensV5.Colors.cardBorder(isDarkMode).opacity(0.5))
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text("$\(Int(amount))")
                            .font(DesignTokensV5.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }
                }
            }
        }
    }
}

// MARK: - Donut Chart V5
struct DonutChartV5: View {
    let data: [CategoryExpense]
    let isDarkMode: Bool

    var total: Double {
        data.map { $0.amount }.reduce(0, +)
    }

    var body: some View {
        ZStack {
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

            Chart(data) { item in
                SectorMark(
                    angle: .value("Amount", item.amount),
                    innerRadius: .ratio(0.55),
                    angularInset: 1.5
                )
                .foregroundStyle(item.color)
                .cornerRadius(4)
            }

            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 70, height: 70)

            VStack(spacing: 2) {
                Text("$\(Int(total))")
                    .font(DesignTokensV5.Typography.h3)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                Text("Total")
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }
        }
    }
}

// MARK: - Progress Ring V5
struct ProgressRingV5: View {
    let progress: Double
    let title: String
    let value: String
    let color: Color
    let isDarkMode: Bool

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 8)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        color,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .shadow(color: color.opacity(0.4), radius: 4)

                Text("\(Int(progress * 100))%")
                    .font(DesignTokensV5.Typography.label)
                    .fontWeight(.bold)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
            }
            .frame(width: 70, height: 70)

            Text(title)
                .font(DesignTokensV5.Typography.labelSmall)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            Text(value)
                .font(DesignTokensV5.Typography.bodySmall)
                .fontWeight(.semibold)
                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Tables Section V5
struct TablesSectionV5: View {
    let isDarkMode: Bool

    let transactionData = [
        ("Grocery Store", "Food", -85.50, "Today"),
        ("Salary Deposit", "Income", 3200.00, "Yesterday"),
        ("Netflix", "Entertainment", -15.99, "Jan 12"),
        ("Gas Station", "Transport", -45.00, "Jan 11"),
        ("Freelance Work", "Income", 450.00, "Jan 10")
    ]

    private var tileVariant: DesignTokensV5.Colors.TileVariant {
        isDarkMode ? .graphite : .cobalt
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV5(title: "Data Display", subtitle: "Table Components", isDarkMode: isDarkMode)

            LayeredTileV5(variant: tileVariant, depth: .level3, isDarkMode: isDarkMode) {
                Text("RECENT TRANSACTIONS")
                    .font(DesignTokensV5.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                VStack(spacing: 0) {
                    ForEach(transactionData.indices, id: \.self) { index in
                        let item = transactionData[index]
                        TransactionRowV5(
                            title: item.0,
                            category: item.1,
                            amount: item.2,
                            date: item.3,
                            isDarkMode: isDarkMode
                        )

                        if index < transactionData.count - 1 {
                            Divider()
                                .background(DesignTokensV5.Colors.cardBorder(isDarkMode))
                        }
                    }
                }
            }
        }
    }
}

struct TransactionRowV5: View {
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
        case "Food": return DesignTokensV5.Colors.chartRose
        case "Income": return DesignTokensV5.Colors.positive
        case "Entertainment": return DesignTokensV5.Colors.secondary
        case "Transport": return DesignTokensV5.Colors.info
        default: return DesignTokensV5.Colors.chartAmber
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: categoryIcon)
                .font(.system(size: 16))
                .foregroundStyle(categoryColor)
                .frame(width: 36, height: 36)
                .background(categoryColor.opacity(isDarkMode ? 0.2 : 0.15), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignTokensV5.Typography.body)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                Text(category)
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(isIncome ? "+$\(String(format: "%.2f", amount))" : "-$\(String(format: "%.2f", abs(amount)))")
                    .font(DesignTokensV5.Typography.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(isIncome ? DesignTokensV5.Colors.positive : DesignTokensV5.Colors.negative)

                Text(date)
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }
        }
        .padding(.vertical, 12)
    }
}

// MARK: - Components Section V5
struct ComponentsSectionV5: View {
    let isDarkMode: Bool

    private var tileVariant: DesignTokensV5.Colors.TileVariant {
        isDarkMode ? .graphite : .cobalt
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV5(title: "Metrics", subtitle: "Data Display Cards", isDarkMode: isDarkMode)

            HStack(spacing: 12) {
                MetricCardV5(
                    label: "TOTAL SPENT",
                    value: "$2,450",
                    icon: "arrow.down.right",
                    color: DesignTokensV5.Colors.negative,
                    isDarkMode: isDarkMode
                )

                MetricCardV5(
                    label: "INCOME",
                    value: "$5,200",
                    icon: "arrow.up.right",
                    color: DesignTokensV5.Colors.positive,
                    isDarkMode: isDarkMode
                )
            }

            SectionHeaderV5(title: "Buttons", subtitle: "Interactive Elements", isDarkMode: isDarkMode)

            LayeredTileV5(variant: tileVariant, depth: .level2, isDarkMode: isDarkMode) {
                Text("PRIMARY ACTIONS")
                    .font(DesignTokensV5.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                HStack(spacing: 12) {
                    PrimaryButtonV5(title: "Add Expense", icon: "plus", isDarkMode: isDarkMode)
                    SecondaryButtonV5(title: "Export", icon: "square.and.arrow.up", isDarkMode: isDarkMode)
                }

                Text("STATUS BADGES")
                    .font(DesignTokensV5.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    .padding(.top, 12)

                HStack(spacing: 8) {
                    StatusPillV5(text: "Complete", color: DesignTokensV5.Colors.positive, isDarkMode: isDarkMode)
                    StatusPillV5(text: "Pending", color: DesignTokensV5.Colors.warning, isDarkMode: isDarkMode)
                    StatusPillV5(text: "Failed", color: DesignTokensV5.Colors.negative, isDarkMode: isDarkMode)
                }
            }
        }
    }
}

struct MetricCardV5: View {
    let label: String
    let value: String
    let icon: String
    let color: Color
    let isDarkMode: Bool

    private var tileVariant: DesignTokensV5.Colors.TileVariant {
        isDarkMode ? .graphite : .cobalt
    }

    var body: some View {
        LayeredTileV5(variant: tileVariant, depth: .level2, isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(label)
                        .font(DesignTokensV5.Typography.labelSmall)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                    Spacer()

                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(color)
                        .frame(width: 32, height: 32)
                        .background(color.opacity(isDarkMode ? 0.25 : 0.2), in: RoundedRectangle(cornerRadius: 10))
                }

                Text(value)
                    .font(DesignTokensV5.Typography.displayMedium)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
            }
        }
    }
}

struct PrimaryButtonV5: View {
    let title: String
    let icon: String
    let isDarkMode: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
            Text(title)
                .font(DesignTokensV5.Typography.label)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            LinearGradient(
                colors: [DesignTokensV5.Colors.info, DesignTokensV5.Colors.secondary],
                startPoint: .leading,
                endPoint: .trailing
            ),
            in: Capsule()
        )
        .foregroundStyle(.white)
        .shadow(color: DesignTokensV5.Colors.info.opacity(0.4), radius: 8, y: 4)
    }
}

struct SecondaryButtonV5: View {
    let title: String
    let icon: String
    let isDarkMode: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
            Text(title)
                .font(DesignTokensV5.Typography.label)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule()
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
    }
}

struct StatusPillV5: View {
    let text: String
    let color: Color
    let isDarkMode: Bool

    var body: some View {
        Text(text.uppercased())
            .font(DesignTokensV5.Typography.labelSmall)
            .tracking(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(color.opacity(isDarkMode ? 0.3 : 0.2), in: Capsule())
            .foregroundStyle(color)
    }
}

// MARK: - Forms Section V5
struct FormsSectionV5: View {
    let isDarkMode: Bool
    @State private var textValue = ""
    @State private var amountValue = "125.00"
    @State private var toggleValue = true
    @State private var selectedCategory = "Food"

    let categories = ["Food", "Transport", "Shopping", "Bills", "Health", "Other"]

    private var tileVariant: DesignTokensV5.Colors.TileVariant {
        isDarkMode ? .graphite : .cobalt
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV5(title: "Inputs", subtitle: "Form Elements", isDarkMode: isDarkMode)

            LayeredTileV5(variant: tileVariant, depth: .level2, isDarkMode: isDarkMode) {
                Text("TEXT FIELDS")
                    .font(DesignTokensV5.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                VStack(spacing: 16) {
                    GlassTextFieldV5(
                        label: "EXPENSE TITLE",
                        placeholder: "Enter expense name",
                        text: $textValue,
                        isDarkMode: isDarkMode
                    )

                    GlassAmountFieldV5(
                        label: "AMOUNT",
                        amount: $amountValue,
                        isDarkMode: isDarkMode
                    )

                    GlassSearchFieldV5(
                        placeholder: "Search expenses...",
                        text: $textValue,
                        isDarkMode: isDarkMode
                    )
                }
            }

            LayeredTileV5(variant: tileVariant, depth: .level2, isDarkMode: isDarkMode) {
                Text("CONTROLS")
                    .font(DesignTokensV5.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                HStack {
                    Text("Enable Notifications")
                        .font(DesignTokensV5.Typography.body)
                        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                    Spacer()

                    Toggle("", isOn: $toggleValue)
                        .tint(DesignTokensV5.Colors.info)
                }
                .padding(14)
                .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))

                Text("CATEGORY")
                    .font(DesignTokensV5.Typography.labelSmall)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    .padding(.top, 8)

                FlowLayoutV5(spacing: 8) {
                    ForEach(categories, id: \.self) { category in
                        Button {
                            selectedCategory = category
                        } label: {
                            Text(category)
                                .font(DesignTokensV5.Typography.label)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background {
                                    if selectedCategory == category {
                                        Capsule()
                                            .fill(DesignTokensV5.Colors.info)
                                    } else {
                                        Capsule()
                                            .fill(.ultraThinMaterial)
                                    }
                                }
                                .overlay(
                                    Capsule()
                                        .stroke(
                                            selectedCategory == category
                                                ? Color.clear
                                                : DesignTokensV5.Colors.cardBorder(isDarkMode),
                                            lineWidth: 1
                                        )
                                )
                                .foregroundStyle(
                                    selectedCategory == category
                                        ? .white
                                        : DesignTokensV5.Colors.foreground(isDarkMode)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct GlassTextFieldV5: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(DesignTokensV5.Typography.labelSmall)
                .tracking(2)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            TextField(placeholder, text: $text)
                .padding(14)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
                )
                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
        }
    }
}

struct GlassAmountFieldV5: View {
    let label: String
    @Binding var amount: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(DesignTokensV5.Typography.labelSmall)
                .tracking(2)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            HStack {
                Text("$")
                    .font(DesignTokensV5.Typography.h2)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                TextField("0.00", text: $amount)
                    .font(DesignTokensV5.Typography.h2)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
            }
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
            )
        }
    }
}

struct GlassSearchFieldV5: View {
    let placeholder: String
    @Binding var text: String
    let isDarkMode: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            TextField(placeholder, text: $text)
                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }
}

// MARK: - Flow Layout V5
struct FlowLayoutV5: Layout {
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
#Preview("Light Mode (Blue Sky)") {
    NavigationStack {
        DesignSystemV5View()
    }
}

#Preview("Dark Mode (Night Sky)") {
    NavigationStack {
        DesignSystemV5View()
            .onAppear {
                // This would need state management to default to dark
            }
    }
    .preferredColorScheme(.dark)
}
