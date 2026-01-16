//
//  DesignSystemV3View.swift
//  SparrowExpenses
//
//  Design System Showcase - Version 3
//  iOS 26 Liquid Glass + V2 Colors + V1 Industry Elements
//

import SwiftUI

// MARK: - V3 Design Tokens (Liquid Glass)
struct DesignTokensV3 {

    // MARK: - Colors (From V2)
    struct Colors {
        // Background Gradients
        static func backgroundGradient(_ isDark: Bool) -> LinearGradient {
            isDark ? darkBackgroundGradient : lightBackgroundGradient
        }

        private static let darkBackgroundGradient = LinearGradient(
            colors: [
                Color(hex: "0f0c29") ?? .black,
                Color(hex: "302b63") ?? .indigo,
                Color(hex: "24243e") ?? .purple
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        private static let lightBackgroundGradient = LinearGradient(
            colors: [
                Color(hex: "faf5ff") ?? .purple.opacity(0.05),
                Color(hex: "f0f9ff") ?? .blue.opacity(0.05),
                Color(hex: "f0fdf4") ?? .green.opacity(0.05)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        // Foreground
        static func foreground(_ isDark: Bool) -> Color {
            isDark ? Color(hex: "f8fafc") ?? .white : Color(hex: "0f172a") ?? .black
        }

        static func muted(_ isDark: Bool) -> Color {
            isDark ? Color(hex: "94a3b8") ?? .gray : Color(hex: "64748b") ?? .gray
        }

        static func subtle(_ isDark: Bool) -> Color {
            isDark ? Color(hex: "475569") ?? .gray : Color(hex: "cbd5e1") ?? .gray
        }

        // Semantic Colors
        static let primary = Color(hex: "6366f1") ?? .indigo
        static let positive = Color(hex: "22c55e") ?? .green
        static let negative = Color(hex: "ef4444") ?? .red
        static let warning = Color(hex: "f59e0b") ?? .orange
        static let info = Color(hex: "0ea5e9") ?? .cyan

        // Glass Tints
        static func glassTint(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.08) : Color.white.opacity(0.6)
        }

        static func glassBorder(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.15) : Color.black.opacity(0.08)
        }

        // Category Colors (From V1)
        static let categoryColors: [(name: String, color: Color, icon: String)] = [
            ("Food", Color(hex: "f97316") ?? .orange, "fork.knife"),
            ("Transport", Color(hex: "06b6d4") ?? .cyan, "car.fill"),
            ("Shopping", Color(hex: "ec4899") ?? .pink, "bag.fill"),
            ("Bills", Color(hex: "eab308") ?? .yellow, "bolt.fill"),
            ("Health", Color(hex: "ef4444") ?? .red, "heart.fill"),
            ("Entertainment", Color(hex: "8b5cf6") ?? .purple, "tv.fill"),
            ("Travel", Color(hex: "3b82f6") ?? .blue, "airplane"),
            ("Other", Color(hex: "64748b") ?? .gray, "ellipsis.circle.fill")
        ]
    }

    // MARK: - Typography (From V1 + Enhanced)
    struct Typography {
        // Display - Liquid Glass Numbers
        static let displayHero = Font.system(size: 64, weight: .bold, design: .rounded)
        static let displayLarge = Font.system(size: 48, weight: .bold, design: .rounded)
        static let displayMedium = Font.system(size: 36, weight: .semibold, design: .rounded)
        static let displaySmall = Font.system(size: 28, weight: .semibold, design: .rounded)

        // Headers - SF Pro
        static let h1 = Font.system(size: 28, weight: .bold, design: .default)
        static let h2 = Font.system(size: 22, weight: .semibold, design: .default)
        static let h3 = Font.system(size: 18, weight: .semibold, design: .default)

        // Body
        static let bodyLarge = Font.system(size: 17, weight: .regular)
        static let body = Font.system(size: 15, weight: .regular)
        static let bodySmall = Font.system(size: 13, weight: .regular)

        // Labels - Uppercase
        static let label = Font.system(size: 12, weight: .semibold)
        static let labelSmall = Font.system(size: 10, weight: .semibold)
        static let micro = Font.system(size: 9, weight: .bold)
    }

    // MARK: - Spacing (From V1)
    struct Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
    }

    // MARK: - Radius (iOS 26 Liquid)
    struct Radius {
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let pill: CGFloat = 999
    }

    // MARK: - Glass Materials
    enum GlassMaterial {
        case ultraThin
        case thin
        case regular
        case thick

        @ViewBuilder
        var material: some View {
            switch self {
            case .ultraThin:
                Rectangle().fill(.ultraThinMaterial)
            case .thin:
                Rectangle().fill(.thinMaterial)
            case .regular:
                Rectangle().fill(.regularMaterial)
            case .thick:
                Rectangle().fill(.thickMaterial)
            }
        }
    }
}

// MARK: - Main V3 Design System View
struct DesignSystemV3View: View {
    @State private var selectedSection: SectionV3 = .overview
    @State private var isDarkMode: Bool = true

    enum SectionV3: String, CaseIterable {
        case overview = "Overview"
        case colors = "Colors"
        case glass = "Glass"
        case typography = "Typography"
        case components = "Components"
        case forms = "Forms"
        case motion = "Motion"
    }

    var body: some View {
        ZStack {
            // Animated Background
            DesignTokensV3.Colors.backgroundGradient(isDarkMode)
                .ignoresSafeArea()

            // Floating orbs for depth (iOS 26 style)
            FloatingOrbsView(isDarkMode: isDarkMode)
                .ignoresSafeArea()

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
                    .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
            }
            ToolbarItem(placement: .primaryAction) {
                LiquidToggle(isDarkMode: $isDarkMode)
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    // MARK: - Header
    private var headerSection: some View {
        LiquidGlassCard(isDarkMode: isDarkMode) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("SPARROW")
                        .font(DesignTokensV3.Typography.label)
                        .tracking(3)
                        .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                    Text("Design System")
                        .font(DesignTokensV3.Typography.h1)
                        .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("VERSION")
                        .font(DesignTokensV3.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                    Text("3.0")
                        .font(DesignTokensV3.Typography.displaySmall)
                        .foregroundStyle(DesignTokensV3.Colors.primary)
                }
            }

            HStack(spacing: 8) {
                GlassBadge(text: "Liquid Glass", icon: "drop.fill", color: .cyan, isDarkMode: isDarkMode)
                GlassBadge(text: "iOS 26", icon: "apple.logo", color: .indigo, isDarkMode: isDarkMode)

                Spacer()

                Text("JAN 2026")
                    .font(DesignTokensV3.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
            }
        }
        .padding()
    }

    // MARK: - Section Tabs
    private var sectionTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SectionV3.allCases, id: \.self) { section in
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            selectedSection = section
                        }
                    } label: {
                        Text(section.rawValue)
                            .font(DesignTokensV3.Typography.label)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background {
                                if selectedSection == section {
                                    Capsule()
                                        .fill(DesignTokensV3.Colors.primary)
                                } else {
                                    Capsule()
                                        .fill(DesignTokensV3.Colors.glassTint(isDarkMode))
                                        .overlay(
                                            Capsule()
                                                .stroke(DesignTokensV3.Colors.glassBorder(isDarkMode), lineWidth: 1)
                                        )
                                }
                            }
                            .foregroundStyle(
                                selectedSection == section
                                    ? .white
                                    : DesignTokensV3.Colors.foreground(isDarkMode)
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
                OverviewSectionV3(isDarkMode: isDarkMode)
            case .colors:
                ColorsSectionV3(isDarkMode: isDarkMode)
            case .glass:
                GlassSectionV3(isDarkMode: isDarkMode)
            case .typography:
                TypographySectionV3(isDarkMode: isDarkMode)
            case .components:
                ComponentsSectionV3(isDarkMode: isDarkMode)
            case .forms:
                FormsSectionV3(isDarkMode: isDarkMode)
            case .motion:
                MotionSectionV3(isDarkMode: isDarkMode)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 40)
    }
}

// MARK: - Liquid Glass Card Component
struct LiquidGlassCard<Content: View>: View {
    let isDarkMode: Bool
    let material: DesignTokensV3.GlassMaterial
    @ViewBuilder let content: Content

    init(
        isDarkMode: Bool,
        material: DesignTokensV3.GlassMaterial = .regular,
        @ViewBuilder content: () -> Content
    ) {
        self.isDarkMode = isDarkMode
        self.material = material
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
                // Base Material
                RoundedRectangle(cornerRadius: DesignTokensV3.Radius.lg)
                    .fill(isDarkMode ? .ultraThinMaterial : .regularMaterial)

                // Subtle tint overlay
                RoundedRectangle(cornerRadius: DesignTokensV3.Radius.lg)
                    .fill(DesignTokensV3.Colors.glassTint(isDarkMode))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignTokensV3.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokensV3.Radius.lg)
                .stroke(
                    LinearGradient(
                        colors: isDarkMode
                            ? [Color.white.opacity(0.2), Color.white.opacity(0.05)]
                            : [Color.white.opacity(0.8), Color.white.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(
            color: isDarkMode ? .black.opacity(0.3) : .black.opacity(0.08),
            radius: 20, x: 0, y: 10
        )
    }
}

// MARK: - Floating Orbs Background
struct FloatingOrbsView: View {
    let isDarkMode: Bool
    @State private var animate = false

    var body: some View {
        ZStack {
            // Large orb
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            DesignTokensV3.Colors.primary.opacity(isDarkMode ? 0.3 : 0.15),
                            DesignTokensV3.Colors.primary.opacity(0)
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 150
                    )
                )
                .frame(width: 300, height: 300)
                .offset(x: animate ? 50 : -50, y: animate ? -100 : -150)
                .blur(radius: 60)

            // Medium orb
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            DesignTokensV3.Colors.info.opacity(isDarkMode ? 0.25 : 0.12),
                            DesignTokensV3.Colors.info.opacity(0)
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 100
                    )
                )
                .frame(width: 200, height: 200)
                .offset(x: animate ? -80 : 80, y: animate ? 200 : 250)
                .blur(radius: 40)

            // Small orb
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            DesignTokensV3.Colors.positive.opacity(isDarkMode ? 0.2 : 0.1),
                            DesignTokensV3.Colors.positive.opacity(0)
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 80
                    )
                )
                .frame(width: 160, height: 160)
                .offset(x: animate ? 100 : 60, y: animate ? 400 : 450)
                .blur(radius: 30)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}

// MARK: - Liquid Toggle
struct LiquidToggle: View {
    @Binding var isDarkMode: Bool

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) {
                isDarkMode.toggle()
            }
        } label: {
            ZStack {
                Capsule()
                    .fill(isDarkMode ? .ultraThinMaterial : .regularMaterial)
                    .frame(width: 60, height: 32)
                    .overlay(
                        Capsule()
                            .stroke(
                                isDarkMode
                                    ? Color.white.opacity(0.2)
                                    : Color.black.opacity(0.1),
                                lineWidth: 1
                            )
                    )

                HStack {
                    if isDarkMode { Spacer() }

                    Circle()
                        .fill(isDarkMode ? Color.indigo : Color.orange)
                        .frame(width: 26, height: 26)
                        .overlay {
                            Image(systemName: isDarkMode ? "moon.fill" : "sun.max.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .shadow(color: isDarkMode ? .indigo.opacity(0.5) : .orange.opacity(0.5), radius: 4)

                    if !isDarkMode { Spacer() }
                }
                .padding(.horizontal, 3)
                .frame(width: 60)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Glass Badge
struct GlassBadge: View {
    let text: String
    let icon: String
    let color: Color
    let isDarkMode: Bool

    var body: some View {
        Label(text, systemImage: icon)
            .font(DesignTokensV3.Typography.labelSmall)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(color.opacity(isDarkMode ? 0.2 : 0.15), in: Capsule())
            .foregroundStyle(color)
    }
}

// MARK: - Section Header V3
struct SectionHeaderV3: View {
    let title: String
    let subtitle: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(DesignTokensV3.Typography.label)
                .tracking(2)
                .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

            Text(subtitle)
                .font(DesignTokensV3.Typography.h3)
                .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
        }
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
}

// MARK: - Overview Section V3
struct OverviewSectionV3: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV3(title: "Philosophy", subtitle: "Design Principles", isDarkMode: isDarkMode)

            VStack(spacing: 12) {
                PrincipleCardV3(
                    icon: "drop.fill",
                    title: "Liquid Glass",
                    description: "iOS 26's fluid materials with dynamic blur, translucency, and depth that responds to content.",
                    color: .cyan,
                    isDarkMode: isDarkMode
                )

                PrincipleCardV3(
                    icon: "eye",
                    title: "Clarity",
                    description: "Financial data should be instantly understandable with clear hierarchy and purposeful color.",
                    color: DesignTokensV3.Colors.primary,
                    isDarkMode: isDarkMode
                )

                PrincipleCardV3(
                    icon: "hand.tap",
                    title: "Effortless",
                    description: "Adding expenses takes seconds. Every interaction is optimized for speed and delight.",
                    color: DesignTokensV3.Colors.positive,
                    isDarkMode: isDarkMode
                )

                PrincipleCardV3(
                    icon: "sparkles",
                    title: "Adaptive",
                    description: "Seamlessly transitions between light and dark modes with consistent visual language.",
                    color: DesignTokensV3.Colors.warning,
                    isDarkMode: isDarkMode
                )
            }

            SectionHeaderV3(title: "Brand", subtitle: "App Identity", isDarkMode: isDarkMode)

            LiquidGlassCard(isDarkMode: isDarkMode) {
                HStack(spacing: 16) {
                    // App Icon with Liquid Glass effect
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(
                                LinearGradient(
                                    colors: [DesignTokensV3.Colors.primary, DesignTokensV3.Colors.info],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 72, height: 72)

                        Image(systemName: "bird.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(.white)
                    }
                    .shadow(color: DesignTokensV3.Colors.primary.opacity(0.4), radius: 12)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Sparrow")
                            .font(DesignTokensV3.Typography.h2)
                            .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))

                        Text("Personal Expense Tracker")
                            .font(DesignTokensV3.Typography.body)
                            .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                        Text("Track smarter. Spend wiser.")
                            .font(DesignTokensV3.Typography.bodySmall)
                            .italic()
                            .foregroundStyle(DesignTokensV3.Colors.primary)
                    }
                }
            }
        }
    }
}

struct PrincipleCardV3: View {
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
                    .font(DesignTokensV3.Typography.h3)
                    .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))

                Text(description)
                    .font(DesignTokensV3.Typography.bodySmall)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(isDarkMode ? .ultraThinMaterial : .thinMaterial)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DesignTokensV3.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
    }
}

// MARK: - Colors Section V3
struct ColorsSectionV3: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV3(title: "Palette", subtitle: "Semantic Colors", isDarkMode: isDarkMode)

            LiquidGlassCard(isDarkMode: isDarkMode) {
                Text("SEMANTIC")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    SemanticColorV3(name: "Primary", color: DesignTokensV3.Colors.primary, hex: "6366F1", isDarkMode: isDarkMode)
                    SemanticColorV3(name: "Positive", color: DesignTokensV3.Colors.positive, hex: "22C55E", isDarkMode: isDarkMode)
                    SemanticColorV3(name: "Negative", color: DesignTokensV3.Colors.negative, hex: "EF4444", isDarkMode: isDarkMode)
                    SemanticColorV3(name: "Warning", color: DesignTokensV3.Colors.warning, hex: "F59E0B", isDarkMode: isDarkMode)
                }
            }

            SectionHeaderV3(title: "Categories", subtitle: "Expense Colors", isDarkMode: isDarkMode)

            LiquidGlassCard(isDarkMode: isDarkMode) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
                    ForEach(DesignTokensV3.Colors.categoryColors, id: \.name) { item in
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(item.color.opacity(0.2))
                                    .frame(width: 48, height: 48)

                                Image(systemName: item.icon)
                                    .font(.title3)
                                    .foregroundStyle(item.color)
                            }

                            Text(item.name)
                                .font(DesignTokensV3.Typography.labelSmall)
                                .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                        }
                    }
                }
            }
        }
    }
}

struct SemanticColorV3: View {
    let name: String
    let color: Color
    let hex: String
    let isDarkMode: Bool

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(color)
                .frame(width: 40, height: 40)
                .shadow(color: color.opacity(0.4), radius: 6)

            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(DesignTokensV3.Typography.body)
                    .fontWeight(.medium)
                    .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))

                Text("#\(hex)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
            }

            Spacer()
        }
        .padding(10)
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Glass Section V3
struct GlassSectionV3: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV3(title: "Materials", subtitle: "iOS 26 Liquid Glass", isDarkMode: isDarkMode)

            // Material Showcase
            VStack(spacing: 12) {
                GlassMaterialPreview(name: "Ultra Thin", description: "Subtle blur, maximum transparency", material: .ultraThinMaterial, isDarkMode: isDarkMode)
                GlassMaterialPreview(name: "Thin", description: "Light blur, high transparency", material: .thinMaterial, isDarkMode: isDarkMode)
                GlassMaterialPreview(name: "Regular", description: "Balanced blur and transparency", material: .regularMaterial, isDarkMode: isDarkMode)
                GlassMaterialPreview(name: "Thick", description: "Heavy blur, solid feel", material: .thickMaterial, isDarkMode: isDarkMode)
            }

            SectionHeaderV3(title: "Depth", subtitle: "Layering System", isDarkMode: isDarkMode)

            LiquidGlassCard(isDarkMode: isDarkMode) {
                Text("ELEVATION LAYERS")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                ZStack {
                    // Layer 3 (Background)
                    RoundedRectangle(cornerRadius: 16)
                        .fill(isDarkMode ? .ultraThinMaterial : .thinMaterial)
                        .frame(height: 100)
                        .overlay(
                            Text("Background Layer")
                                .font(DesignTokensV3.Typography.bodySmall)
                                .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                        )
                        .offset(y: 40)

                    // Layer 2 (Middle)
                    RoundedRectangle(cornerRadius: 16)
                        .fill(isDarkMode ? .thinMaterial : .regularMaterial)
                        .frame(height: 100)
                        .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
                        .overlay(
                            Text("Middle Layer")
                                .font(DesignTokensV3.Typography.bodySmall)
                                .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                        )
                        .offset(y: 20)

                    // Layer 1 (Foreground)
                    RoundedRectangle(cornerRadius: 16)
                        .fill(isDarkMode ? .regularMaterial : .thickMaterial)
                        .frame(height: 100)
                        .shadow(color: .black.opacity(0.15), radius: 15, y: 8)
                        .overlay(
                            Text("Foreground Layer")
                                .font(DesignTokensV3.Typography.body)
                                .fontWeight(.medium)
                                .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
                        )
                }
                .frame(height: 160)
            }
        }
    }
}

struct GlassMaterialPreview<M: ShapeStyle>: View {
    let name: String
    let description: String
    let material: M
    let isDarkMode: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(DesignTokensV3.Typography.h3)
                    .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))

                Text(description)
                    .font(DesignTokensV3.Typography.bodySmall)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
            }

            Spacer()

            RoundedRectangle(cornerRadius: 12)
                .fill(material)
                .frame(width: 60, height: 60)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(DesignTokensV3.Colors.glassBorder(isDarkMode), lineWidth: 1)
                )
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(material)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DesignTokensV3.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
    }
}

// MARK: - Typography Section V3
struct TypographySectionV3: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV3(title: "Type Scale", subtitle: "SF Pro & Rounded", isDarkMode: isDarkMode)

            LiquidGlassCard(isDarkMode: isDarkMode) {
                Text("DISPLAY")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                VStack(alignment: .leading, spacing: 16) {
                    TypeRowV3(label: "Hero", sample: "$24,850", font: DesignTokensV3.Typography.displayHero, spec: "64pt Bold Rounded", isDarkMode: isDarkMode)
                    TypeRowV3(label: "Large", sample: "$12,345", font: DesignTokensV3.Typography.displayLarge, spec: "48pt Bold Rounded", isDarkMode: isDarkMode)
                    TypeRowV3(label: "Medium", sample: "$5,280", font: DesignTokensV3.Typography.displayMedium, spec: "36pt Semibold Rounded", isDarkMode: isDarkMode)
                }
            }

            LiquidGlassCard(isDarkMode: isDarkMode) {
                Text("HEADERS")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                VStack(alignment: .leading, spacing: 12) {
                    TypeRowV3(label: "H1", sample: "Dashboard", font: DesignTokensV3.Typography.h1, spec: "28pt Bold", isDarkMode: isDarkMode)
                    TypeRowV3(label: "H2", sample: "Monthly Overview", font: DesignTokensV3.Typography.h2, spec: "22pt Semibold", isDarkMode: isDarkMode)
                    TypeRowV3(label: "H3", sample: "Recent Expenses", font: DesignTokensV3.Typography.h3, spec: "18pt Semibold", isDarkMode: isDarkMode)
                }
            }

            LiquidGlassCard(isDarkMode: isDarkMode) {
                Text("BODY & LABELS")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                VStack(alignment: .leading, spacing: 12) {
                    TypeRowV3(label: "Body Large", sample: "Track your daily expenses", font: DesignTokensV3.Typography.bodyLarge, spec: "17pt Regular", isDarkMode: isDarkMode)
                    TypeRowV3(label: "Body", sample: "All amounts in USD", font: DesignTokensV3.Typography.body, spec: "15pt Regular", isDarkMode: isDarkMode)

                    Divider()
                        .background(DesignTokensV3.Colors.glassBorder(isDarkMode))

                    HStack {
                        Text("LABEL UPPERCASE")
                            .font(DesignTokensV3.Typography.label)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                        Spacer()
                        Text("12pt Semibold")
                            .font(DesignTokensV3.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV3.Colors.subtle(isDarkMode))
                    }
                }
            }
        }
    }
}

struct TypeRowV3: View {
    let label: String
    let sample: String
    let font: Font
    let spec: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(DesignTokensV3.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV3.Colors.primary)
                Spacer()
                Text(spec)
                    .font(DesignTokensV3.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV3.Colors.subtle(isDarkMode))
            }

            Text(sample)
                .font(font)
                .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
        }
    }
}

// MARK: - Components Section V3
struct ComponentsSectionV3: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV3(title: "Metrics", subtitle: "Data Cards", isDarkMode: isDarkMode)

            // Metrics Grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricCardV3(label: "TOTAL SPENT", value: "$2,450", icon: "arrow.down.right", color: DesignTokensV3.Colors.negative, isDarkMode: isDarkMode)
                MetricCardV3(label: "INCOME", value: "$5,200", icon: "arrow.up.right", color: DesignTokensV3.Colors.positive, isDarkMode: isDarkMode)
                MetricCardV3(label: "SAVINGS", value: "$2,750", icon: "piggybank.fill", color: DesignTokensV3.Colors.info, isDarkMode: isDarkMode)
                MetricCardV3(label: "BUDGET", value: "82%", icon: "chart.pie.fill", color: DesignTokensV3.Colors.warning, isDarkMode: isDarkMode)
            }

            SectionHeaderV3(title: "Buttons", subtitle: "Interactive Elements", isDarkMode: isDarkMode)

            LiquidGlassCard(isDarkMode: isDarkMode) {
                Text("PRIMARY & SECONDARY")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                HStack(spacing: 12) {
                    LiquidButton(title: "Add Expense", icon: "plus", style: .primary, isDarkMode: isDarkMode)
                    LiquidButton(title: "Export", icon: "square.and.arrow.up", style: .secondary, isDarkMode: isDarkMode)
                }

                Text("SEMANTIC")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                    .padding(.top, 8)

                HStack(spacing: 12) {
                    LiquidButton(title: "Save", icon: "checkmark", style: .positive, isDarkMode: isDarkMode)
                    LiquidButton(title: "Delete", icon: "trash", style: .negative, isDarkMode: isDarkMode)
                }
            }

            SectionHeaderV3(title: "Cards", subtitle: "Content Containers", isDarkMode: isDarkMode)

            // Expense Row Card
            LiquidGlassCard(isDarkMode: isDarkMode) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(DesignTokensV3.Colors.categoryColors[0].color.opacity(0.2))
                            .frame(width: 48, height: 48)

                        Image(systemName: "fork.knife")
                            .font(.title3)
                            .foregroundStyle(DesignTokensV3.Colors.categoryColors[0].color)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Dinner at Nobu")
                            .font(DesignTokensV3.Typography.body)
                            .fontWeight(.medium)
                            .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))

                        Text("Food & Dining")
                            .font(DesignTokensV3.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("-$125.00")
                            .font(DesignTokensV3.Typography.body)
                            .fontWeight(.semibold)
                            .foregroundStyle(DesignTokensV3.Colors.negative)

                        Text("Today")
                            .font(DesignTokensV3.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                    }
                }
            }

            SectionHeaderV3(title: "Progress", subtitle: "Budget Indicators", isDarkMode: isDarkMode)

            LiquidGlassCard(isDarkMode: isDarkMode) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Monthly Budget")
                            .font(DesignTokensV3.Typography.body)
                            .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
                        Spacer()
                        Text("$2,450 / $3,000")
                            .font(DesignTokensV3.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(DesignTokensV3.Colors.glassTint(isDarkMode))

                            RoundedRectangle(cornerRadius: 6)
                                .fill(
                                    LinearGradient(
                                        colors: [DesignTokensV3.Colors.primary, DesignTokensV3.Colors.info],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geo.size.width * 0.82)
                                .shadow(color: DesignTokensV3.Colors.primary.opacity(0.4), radius: 4)
                        }
                    }
                    .frame(height: 12)

                    Text("82% used • $550 remaining")
                        .font(DesignTokensV3.Typography.labelSmall)
                        .foregroundStyle(DesignTokensV3.Colors.warning)
                }
            }
        }
    }
}

struct MetricCardV3: View {
    let label: String
    let value: String
    let icon: String
    let color: Color
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(DesignTokensV3.Typography.labelSmall)
                    .tracking(1)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                Spacer()

                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 32, height: 32)
                    .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
            }

            Text(value)
                .font(DesignTokensV3.Typography.displaySmall)
                .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 20)
                .fill(isDarkMode ? .ultraThinMaterial : .regularMaterial)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(DesignTokensV3.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
    }
}

struct LiquidButton: View {
    let title: String
    let icon: String
    let style: ButtonStyleV3
    let isDarkMode: Bool

    enum ButtonStyleV3 {
        case primary, secondary, positive, negative

        var color: Color {
            switch self {
            case .primary: return DesignTokensV3.Colors.primary
            case .secondary: return .clear
            case .positive: return DesignTokensV3.Colors.positive
            case .negative: return DesignTokensV3.Colors.negative
            }
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
            Text(title)
                .font(DesignTokensV3.Typography.label)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background {
            if style == .secondary {
                Capsule()
                    .fill(isDarkMode ? .ultraThinMaterial : .thinMaterial)
            } else {
                Capsule()
                    .fill(style.color)
            }
        }
        .overlay {
            if style == .secondary {
                Capsule()
                    .stroke(DesignTokensV3.Colors.glassBorder(isDarkMode), lineWidth: 1)
            }
        }
        .foregroundStyle(style == .secondary ? DesignTokensV3.Colors.foreground(isDarkMode) : .white)
    }
}

// MARK: - Forms Section V3
struct FormsSectionV3: View {
    let isDarkMode: Bool
    @State private var textValue = ""
    @State private var amountValue = "125.00"
    @State private var toggleValue = true
    @State private var selectedCategory = "Food"

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV3(title: "Inputs", subtitle: "Form Elements", isDarkMode: isDarkMode)

            LiquidGlassCard(isDarkMode: isDarkMode) {
                Text("TEXT FIELDS")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                VStack(spacing: 16) {
                    // Expense Title
                    GlassTextField(label: "EXPENSE TITLE", placeholder: "Enter expense name", text: $textValue, isDarkMode: isDarkMode)

                    // Amount
                    VStack(alignment: .leading, spacing: 6) {
                        Text("AMOUNT")
                            .font(DesignTokensV3.Typography.labelSmall)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                        HStack {
                            Text("$")
                                .font(DesignTokensV3.Typography.h2)
                                .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                            TextField("0.00", text: $amountValue)
                                .font(DesignTokensV3.Typography.h2)
                                .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
                        }
                        .padding(14)
                        .background {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(isDarkMode ? .ultraThinMaterial : .thinMaterial)
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(DesignTokensV3.Colors.glassBorder(isDarkMode), lineWidth: 1)
                        )
                    }

                    // Search
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                        TextField("Search expenses...", text: $textValue)
                            .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
                    }
                    .padding(14)
                    .background {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(isDarkMode ? .ultraThinMaterial : .thinMaterial)
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(DesignTokensV3.Colors.glassBorder(isDarkMode), lineWidth: 1)
                    )
                }
            }

            LiquidGlassCard(isDarkMode: isDarkMode) {
                Text("CONTROLS")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                // Toggle
                HStack {
                    Text("Enable Notifications")
                        .font(DesignTokensV3.Typography.body)
                        .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))

                    Spacer()

                    Toggle("", isOn: $toggleValue)
                        .tint(DesignTokensV3.Colors.primary)
                }
                .padding(14)
                .background {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(isDarkMode ? .ultraThinMaterial : .thinMaterial)
                }

                Text("CATEGORY SELECTION")
                    .font(DesignTokensV3.Typography.labelSmall)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                    .padding(.top, 8)

                // Category Chips
                FlowLayoutV3(spacing: 8) {
                    ForEach(["Food", "Transport", "Shopping", "Bills", "Health", "Other"], id: \.self) { cat in
                        Button {
                            selectedCategory = cat
                        } label: {
                            Text(cat)
                                .font(DesignTokensV3.Typography.label)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background {
                                    if selectedCategory == cat {
                                        Capsule().fill(DesignTokensV3.Colors.primary)
                                    } else {
                                        Capsule().fill(isDarkMode ? .ultraThinMaterial : .thinMaterial)
                                    }
                                }
                                .overlay {
                                    if selectedCategory != cat {
                                        Capsule().stroke(DesignTokensV3.Colors.glassBorder(isDarkMode), lineWidth: 1)
                                    }
                                }
                                .foregroundStyle(selectedCategory == cat ? .white : DesignTokensV3.Colors.foreground(isDarkMode))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct GlassTextField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(DesignTokensV3.Typography.labelSmall)
                .tracking(2)
                .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

            TextField(placeholder, text: $text)
                .padding(14)
                .background {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(isDarkMode ? .ultraThinMaterial : .thinMaterial)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(DesignTokensV3.Colors.glassBorder(isDarkMode), lineWidth: 1)
                )
                .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
        }
    }
}

// MARK: - Motion Section V3
struct MotionSectionV3: View {
    let isDarkMode: Bool
    @State private var isAnimating = false
    @State private var showCard = true
    @State private var pulseScale: CGFloat = 1.0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV3(title: "Animation", subtitle: "Fluid Motion", isDarkMode: isDarkMode)

            LiquidGlassCard(isDarkMode: isDarkMode) {
                Text("SPRING ANIMATIONS")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                        isAnimating.toggle()
                    }
                } label: {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .scaleEffect(isAnimating ? 1.3 : 1.0)
                            .foregroundStyle(DesignTokensV3.Colors.primary)

                        Text("Tap for spring animation")
                            .font(DesignTokensV3.Typography.body)
                            .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))

                        Spacer()
                    }
                    .padding()
                    .background {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(DesignTokensV3.Colors.primary.opacity(0.1))
                    }
                }
                .buttonStyle(.plain)

                Text("TRANSITIONS")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                    .padding(.top, 8)

                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        showCard.toggle()
                    }
                } label: {
                    Text("Toggle card visibility")
                        .font(DesignTokensV3.Typography.body)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(isDarkMode ? .ultraThinMaterial : .thinMaterial)
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(DesignTokensV3.Colors.glassBorder(isDarkMode), lineWidth: 1)
                        )
                        .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
                }
                .buttonStyle(.plain)

                if showCard {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(DesignTokensV3.Colors.positive)
                        Text("Expense saved successfully!")
                            .foregroundStyle(DesignTokensV3.Colors.foreground(isDarkMode))
                    }
                    .font(DesignTokensV3.Typography.body)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(DesignTokensV3.Colors.positive.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
                    .transition(.asymmetric(
                        insertion: .scale.combined(with: .opacity),
                        removal: .opacity
                    ))
                }
            }

            LiquidGlassCard(isDarkMode: isDarkMode) {
                Text("EASING CURVES")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                VStack(spacing: 8) {
                    AnimationCurveV3(name: "spring", description: "Bouncy - buttons, cards", isDarkMode: isDarkMode)
                    AnimationCurveV3(name: "easeInOut", description: "Smooth - transitions", isDarkMode: isDarkMode)
                    AnimationCurveV3(name: "easeOut", description: "Quick start - entry", isDarkMode: isDarkMode)
                    AnimationCurveV3(name: "linear", description: "Constant - progress", isDarkMode: isDarkMode)
                }
            }

            LiquidGlassCard(isDarkMode: isDarkMode) {
                Text("LOADING STATES")
                    .font(DesignTokensV3.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

                HStack(spacing: 32) {
                    VStack(spacing: 8) {
                        ProgressView()
                            .scaleEffect(1.2)
                            .tint(DesignTokensV3.Colors.primary)
                        Text("Spinner")
                            .font(DesignTokensV3.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                    }

                    VStack(spacing: 8) {
                        ProgressView(value: 0.65)
                            .frame(width: 60)
                            .tint(DesignTokensV3.Colors.primary)
                        Text("Progress")
                            .font(DesignTokensV3.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                    }

                    VStack(spacing: 8) {
                        Circle()
                            .fill(DesignTokensV3.Colors.primary)
                            .frame(width: 24, height: 24)
                            .scaleEffect(pulseScale)
                            .onAppear {
                                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                                    pulseScale = 1.3
                                }
                            }
                        Text("Pulse")
                            .font(DesignTokensV3.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

struct AnimationCurveV3: View {
    let name: String
    let description: String
    let isDarkMode: Bool

    var body: some View {
        HStack {
            Text(name)
                .font(DesignTokensV3.Typography.body)
                .fontWeight(.medium)
                .monospaced()
                .frame(width: 90, alignment: .leading)
                .foregroundStyle(DesignTokensV3.Colors.primary)

            Text(description)
                .font(DesignTokensV3.Typography.bodySmall)
                .foregroundStyle(DesignTokensV3.Colors.muted(isDarkMode))

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Flow Layout V3
struct FlowLayoutV3: Layout {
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
        DesignSystemV3View()
    }
}
