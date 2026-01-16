//
//  DesignSystemV2View.swift
//  SparrowExpenses
//
//  Design System Showcase - Version 2
//  Inspired by Glassmorphic Web Platform
//

import SwiftUI

// MARK: - V2 Design Tokens
struct DesignTokensV2 {

    // MARK: - Color Palette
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
                Color(hex: "fdf4ff") ?? .purple.opacity(0.1),  // Very light purple
                Color(hex: "eff6ff") ?? .blue.opacity(0.1),    // Very light blue
                Color(hex: "ecfeff") ?? .cyan.opacity(0.1)     // Very light cyan
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        // Foreground Colors
        static let foregroundDark = Color(hex: "f6fbff") ?? .white
        static let foregroundLight = Color(hex: "1a1a2e") ?? .black  // Darker for better visibility
        static let mutedDark = Color(hex: "b5c6ff") ?? .gray
        static let mutedLight = Color(hex: "374151") ?? .gray  // Darker gray for light mode

        // Theme-aware color helpers
        static func foreground(_ isDark: Bool) -> Color {
            isDark ? foregroundDark : foregroundLight
        }

        static func muted(_ isDark: Bool) -> Color {
            isDark ? mutedDark : mutedLight
        }

        static func cardBackground(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.05) : Color(hex: "f1f5f9")?.opacity(0.8) ?? Color.black.opacity(0.05)
        }

        static func cardBorder(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.1) : Color(hex: "cbd5e1") ?? Color.black.opacity(0.1)
        }

        static func glassBackground(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.1) : Color(hex: "f8fafc")?.opacity(0.9) ?? Color.white.opacity(0.7)
        }

        // Semantic Colors
        static let positive = Color(hex: "10b981") ?? .green      // Emerald - Income/Gains
        static let negative = Color(hex: "f43f5e") ?? .red        // Rose - Expenses/Losses
        static let warning = Color(hex: "fbbf24") ?? .yellow      // Amber - Warnings
        static let info = Color(hex: "38bdf8") ?? .cyan           // Cyan - Info
        static let secondary = Color(hex: "818cf8") ?? .indigo    // Indigo - Secondary

        // Panel Variants
        enum PanelVariant: String, CaseIterable {
            case graphite = "Graphite"
            case aurora = "Aurora"
            case midnight = "Midnight"
            case cobalt = "Cobalt"
            case sunset = "Sunset"
            case rose = "Rose"

            func gradient(isDark: Bool) -> LinearGradient {
                if isDark {
                    return darkGradient
                } else {
                    return lightGradient
                }
            }

            var darkGradient: LinearGradient {
                switch self {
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

        // Chart Colors
        static let chartPrimary = Color(hex: "38bdf8") ?? .cyan
        static let chartSecondary = Color(hex: "34d399") ?? .green
        static let chartAccent = Color(hex: "f87171") ?? .red
        static let chartRose = Color(hex: "ec4899") ?? .pink
        static let chartAmber = Color(hex: "fbbf24") ?? .yellow
        static let chartIndigo = Color(hex: "818cf8") ?? .indigo
    }

    // MARK: - Typography
    struct Typography {
        // Display - For hero numbers
        static let displayXL = Font.system(size: 56, weight: .bold, design: .rounded)
        static let displayLarge = Font.system(size: 42, weight: .bold, design: .rounded)
        static let displayMedium = Font.system(size: 32, weight: .semibold, design: .rounded)

        // Headers
        static let h1 = Font.system(size: 28, weight: .bold, design: .default)
        static let h2 = Font.system(size: 22, weight: .semibold, design: .default)
        static let h3 = Font.system(size: 18, weight: .semibold, design: .default)

        // Body
        static let bodyLarge = Font.system(size: 17, weight: .regular, design: .default)
        static let body = Font.system(size: 15, weight: .regular, design: .default)
        static let bodySmall = Font.system(size: 13, weight: .regular, design: .default)

        // Microcopy (Uppercase with tracking)
        static let label = Font.system(size: 11, weight: .semibold, design: .default)
        static let labelSmall = Font.system(size: 10, weight: .semibold, design: .default)
        static let micro = Font.system(size: 9, weight: .bold, design: .default)
    }

    // MARK: - Spacing
    struct Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
        static let xxxl: CGFloat = 48
    }

    // MARK: - Radius
    struct Radius {
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24      // rounded-3xl equivalent
        static let xl: CGFloat = 32
        static let full: CGFloat = 999   // Pill shape
    }
}

// MARK: - Main V2 Design System View
struct DesignSystemV2View: View {
    @State private var selectedSection: SectionV2 = .overview
    @State private var isDarkMode: Bool = true  // Dark mode default

    enum SectionV2: String, CaseIterable {
        case overview = "Overview"
        case colors = "Colors"
        case panels = "Glass Panels"
        case components = "Components"
        case typography = "Typography"
        case icons = "Icons"
        case forms = "Forms"
    }

    var body: some View {
        ZStack {
            // Background Gradient
            (isDarkMode ? DesignTokensV2.Colors.backgroundGradient : DesignTokensV2.Colors.lightBackgroundGradient)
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
                    .foregroundStyle(isDarkMode ? DesignTokensV2.Colors.foregroundDark : DesignTokensV2.Colors.foregroundLight)
            }
            ToolbarItem(placement: .primaryAction) {
                DarkModeToggleV2(isDarkMode: $isDarkMode)
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    // MARK: - Header
    private var headerSection: some View {
        GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SPARROW EXPENSES")
                        .font(DesignTokensV2.Typography.label)
                        .tracking(3)
                        .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                    Text("Design System")
                        .font(DesignTokensV2.Typography.h1)
                        .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("VERSION")
                        .font(DesignTokensV2.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                    Text("2.0")
                        .font(DesignTokensV2.Typography.displayMedium)
                        .foregroundStyle(DesignTokensV2.Colors.info)
                }
            }

            HStack {
                Label("Glassmorphic", systemImage: "sparkles")
                    .font(DesignTokensV2.Typography.labelSmall)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(DesignTokensV2.Colors.info.opacity(0.2), in: Capsule())
                    .foregroundStyle(DesignTokensV2.Colors.info)

                Label("Dark-First", systemImage: "moon.fill")
                    .font(DesignTokensV2.Typography.labelSmall)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(DesignTokensV2.Colors.secondary.opacity(0.2), in: Capsule())
                    .foregroundStyle(DesignTokensV2.Colors.secondary)

                Spacer()

                Text("JAN 2026")
                    .font(DesignTokensV2.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
            }
        }
        .padding()
    }

    // MARK: - Section Tabs
    private var sectionTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SectionV2.allCases, id: \.self) { section in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedSection = section
                        }
                    } label: {
                        Text(section.rawValue)
                            .font(DesignTokensV2.Typography.label)
                            .tracking(1)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                selectedSection == section
                                    ? DesignTokensV2.Colors.info
                                    : DesignTokensV2.Colors.glassBackground(isDarkMode),
                                in: Capsule()
                            )
                            .overlay(
                                Capsule()
                                    .stroke(DesignTokensV2.Colors.cardBorder(isDarkMode), lineWidth: 1)
                            )
                            .foregroundStyle(
                                selectedSection == section
                                    ? .white
                                    : DesignTokensV2.Colors.foreground(isDarkMode)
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
                OverviewSectionV2(isDarkMode: isDarkMode)
            case .colors:
                ColorsSectionV2(isDarkMode: isDarkMode)
            case .panels:
                PanelsSectionV2(isDarkMode: isDarkMode)
            case .components:
                ComponentsSectionV2(isDarkMode: isDarkMode)
            case .typography:
                TypographySectionV2(isDarkMode: isDarkMode)
            case .icons:
                IconsSectionV2(isDarkMode: isDarkMode)
            case .forms:
                FormsSectionV2(isDarkMode: isDarkMode)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 40)
    }
}

// MARK: - Glass Panel V2 Component
struct GlassPanelV2<Content: View>: View {
    let variant: DesignTokensV2.Colors.PanelVariant
    let isDarkMode: Bool
    @ViewBuilder let content: Content

    init(
        variant: DesignTokensV2.Colors.PanelVariant = .graphite,
        isDarkMode: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        self.variant = variant
        self.isDarkMode = isDarkMode
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                variant.gradient(isDark: isDarkMode)
                    .blur(radius: 0.5)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: DesignTokensV2.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokensV2.Radius.lg)
                .stroke(
                    LinearGradient(
                        colors: isDarkMode
                            ? [Color.white.opacity(0.35), Color.white.opacity(0.1)]
                            : [Color(hex: "94a3b8") ?? .gray.opacity(0.4), Color(hex: "cbd5e1") ?? .gray.opacity(0.2)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: isDarkMode ? .black.opacity(0.3) : .black.opacity(0.08), radius: 20, x: 0, y: 10)
    }
}

// MARK: - Dark Mode Toggle V2
struct DarkModeToggleV2: View {
    @Binding var isDarkMode: Bool

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                isDarkMode.toggle()
            }
        } label: {
            ZStack {
                Capsule()
                    .fill(isDarkMode ? Color.indigo.opacity(0.4) : Color.orange.opacity(0.3))
                    .frame(width: 56, height: 30)
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
                    )

                HStack {
                    if isDarkMode { Spacer() }

                    Circle()
                        .fill(isDarkMode ? Color.indigo : Color.orange)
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

// MARK: - Section Header V2
struct SectionHeaderV2: View {
    let title: String
    let subtitle: String
    var isDarkMode: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(DesignTokensV2.Typography.label)
                .tracking(2)
                .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

            Text(subtitle)
                .font(DesignTokensV2.Typography.h3)
                .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
        }
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
}

// MARK: - Overview Section V2
struct OverviewSectionV2: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV2(title: "Philosophy", subtitle: "Design Principles", isDarkMode: isDarkMode)

            VStack(spacing: 12) {
                DesignPrincipleCardV2(
                    icon: "sparkles",
                    title: "Glassmorphism",
                    description: "Frosted glass panels with depth, blur effects, and layered gradients create visual hierarchy.",
                    color: DesignTokensV2.Colors.info,
                    isDarkMode: isDarkMode
                )

                DesignPrincipleCardV2(
                    icon: "moon.stars.fill",
                    title: "Dark-First",
                    description: "Deep navy gradients reduce eye strain and make financial data pop with vibrant accents.",
                    color: DesignTokensV2.Colors.secondary,
                    isDarkMode: isDarkMode
                )

                DesignPrincipleCardV2(
                    icon: "chart.line.uptrend.xyaxis",
                    title: "Data-Focused",
                    description: "Dense metrics cards, semantic colors for gains/losses, and clear visual hierarchy.",
                    color: DesignTokensV2.Colors.positive,
                    isDarkMode: isDarkMode
                )

                DesignPrincipleCardV2(
                    icon: "hand.tap.fill",
                    title: "Touch-Optimized",
                    description: "Large touch targets, smooth spring animations, and responsive feedback.",
                    color: DesignTokensV2.Colors.chartRose,
                    isDarkMode: isDarkMode
                )
            }

            SectionHeaderV2(title: "Brand", subtitle: "Visual Identity", isDarkMode: isDarkMode)

            GlassPanelV2(variant: .aurora, isDarkMode: isDarkMode) {
                HStack(spacing: 16) {
                    // App Icon
                    RoundedRectangle(cornerRadius: 20)
                        .fill(
                            LinearGradient(
                                colors: [
                                    DesignTokensV2.Colors.info,
                                    DesignTokensV2.Colors.secondary
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 72, height: 72)
                        .overlay {
                            Image(systemName: "chart.line.uptrend.xyaxis.circle.fill")
                                .font(.system(size: 36))
                                .foregroundStyle(.white)
                        }
                        .shadow(color: DesignTokensV2.Colors.info.opacity(0.5), radius: 10)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Sparrow")
                            .font(DesignTokensV2.Typography.h2)
                            .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))

                        Text("Personal Expense Tracker")
                            .font(DesignTokensV2.Typography.body)
                            .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                        Text("Track smarter. Spend wiser.")
                            .font(DesignTokensV2.Typography.bodySmall)
                            .italic()
                            .foregroundStyle(DesignTokensV2.Colors.info)
                    }
                }
            }
        }
    }
}

struct DesignPrincipleCardV2: View {
    let icon: String
    let title: String
    let description: String
    let color: Color
    var isDarkMode: Bool = true

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 44, height: 44)
                .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(DesignTokensV2.Typography.h3)
                    .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))

                Text(description)
                    .font(DesignTokensV2.Typography.bodySmall)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DesignTokensV2.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DesignTokensV2.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }
}

// MARK: - Colors Section V2
struct ColorsSectionV2: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV2(title: "Palette", subtitle: "Semantic Colors", isDarkMode: isDarkMode)

            GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
                Text("SEMANTIC")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    SemanticColorCardV2(name: "Positive", subtitle: "Income / Gains", color: DesignTokensV2.Colors.positive, hex: "10B981", isDarkMode: isDarkMode)
                    SemanticColorCardV2(name: "Negative", subtitle: "Expenses / Loss", color: DesignTokensV2.Colors.negative, hex: "F43F5E", isDarkMode: isDarkMode)
                    SemanticColorCardV2(name: "Warning", subtitle: "Alerts", color: DesignTokensV2.Colors.warning, hex: "FBBF24", isDarkMode: isDarkMode)
                    SemanticColorCardV2(name: "Info", subtitle: "Primary Action", color: DesignTokensV2.Colors.info, hex: "38BDF8", isDarkMode: isDarkMode)
                }
            }

            SectionHeaderV2(title: "Charts", subtitle: "Data Visualization", isDarkMode: isDarkMode)

            GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
                Text("CHART PALETTE")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                HStack(spacing: 12) {
                    ForEach([
                        ("Cyan", DesignTokensV2.Colors.chartPrimary),
                        ("Emerald", DesignTokensV2.Colors.chartSecondary),
                        ("Rose", DesignTokensV2.Colors.chartRose),
                        ("Amber", DesignTokensV2.Colors.chartAmber),
                        ("Indigo", DesignTokensV2.Colors.chartIndigo)
                    ], id: \.0) { name, color in
                        VStack(spacing: 6) {
                            Circle()
                                .fill(color)
                                .frame(width: 40, height: 40)
                                .shadow(color: color.opacity(0.5), radius: 6)

                            Text(name)
                                .font(DesignTokensV2.Typography.labelSmall)
                                .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
                        }
                    }
                }
            }

            SectionHeaderV2(title: "Gradients", subtitle: "Background System", isDarkMode: isDarkMode)

            GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
                Text("BACKGROUND GRADIENT")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                HStack(spacing: 12) {
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(DesignTokensV2.Colors.backgroundGradient)
                            .frame(height: 60)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
                            )
                        Text("Dark Mode")
                            .font(DesignTokensV2.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
                    }

                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(DesignTokensV2.Colors.lightBackgroundGradient)
                            .frame(height: 60)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.black.opacity(0.1), lineWidth: 1)
                            )
                        Text("Light Mode")
                            .font(DesignTokensV2.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
                    }
                }
            }
        }
    }
}

struct SemanticColorCardV2: View {
    let name: String
    let subtitle: String
    let color: Color
    let hex: String
    var isDarkMode: Bool = true

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(color)
                .frame(width: 44, height: 44)
                .shadow(color: color.opacity(0.4), radius: 6)

            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(DesignTokensV2.Typography.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))

                Text(subtitle)
                    .font(DesignTokensV2.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                Text("#\(hex)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode).opacity(0.7))
            }

            Spacer()
        }
        .padding(12)
        .background(DesignTokensV2.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Panels Section V2
struct PanelsSectionV2: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV2(title: "Variants", subtitle: "Glass Panel Styles", isDarkMode: isDarkMode)

            ForEach(DesignTokensV2.Colors.PanelVariant.allCases, id: \.self) { variant in
                GlassPanelV2(variant: variant, isDarkMode: isDarkMode) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(variant.rawValue.uppercased())
                                .font(DesignTokensV2.Typography.label)
                                .tracking(2)
                                .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                            Text("Glass Panel")
                                .font(DesignTokensV2.Typography.h3)
                                .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
                        }

                        Spacer()

                        Text("variant: .\(variant.rawValue.lowercased())")
                            .font(.system(size: 11, design: .monospaced))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(isDarkMode ? Color.black.opacity(0.3) : Color.black.opacity(0.1), in: Capsule())
                            .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
                    }
                }
            }
        }
    }
}

// MARK: - Components Section V2
struct ComponentsSectionV2: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV2(title: "Metrics", subtitle: "Data Display Cards", isDarkMode: isDarkMode)

            // Metrics Cards Row
            HStack(spacing: 12) {
                MetricsCardV2(
                    label: "TOTAL SPENT",
                    value: "$2,450",
                    trend: .negative,
                    icon: "arrow.down.right",
                    color: DesignTokensV2.Colors.negative,
                    isDarkMode: isDarkMode
                )

                MetricsCardV2(
                    label: "INCOME",
                    value: "$5,200",
                    trend: .positive,
                    icon: "arrow.up.right",
                    color: DesignTokensV2.Colors.positive,
                    isDarkMode: isDarkMode
                )
            }

            HStack(spacing: 12) {
                MetricsCardV2(
                    label: "SAVINGS",
                    value: "$2,750",
                    trend: .positive,
                    icon: "piggybank.fill",
                    color: DesignTokensV2.Colors.info,
                    isDarkMode: isDarkMode
                )

                MetricsCardV2(
                    label: "BUDGET",
                    value: "82%",
                    trend: .warning,
                    icon: "chart.pie.fill",
                    color: DesignTokensV2.Colors.warning,
                    isDarkMode: isDarkMode
                )
            }

            SectionHeaderV2(title: "Buttons", subtitle: "Interactive Elements", isDarkMode: isDarkMode)

            GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
                Text("PRIMARY")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                HStack(spacing: 12) {
                    ButtonV2(title: "Add Expense", icon: "plus", style: .primary, isDarkMode: isDarkMode)
                    ButtonV2(title: "Export", icon: "square.and.arrow.up", style: .secondary, isDarkMode: isDarkMode)
                }

                Text("PILLS")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
                    .padding(.top, 8)

                HStack(spacing: 8) {
                    StatusBadgeV2(text: "Complete", status: .complete, isDarkMode: isDarkMode)
                    StatusBadgeV2(text: "In Progress", status: .inProgress, isDarkMode: isDarkMode)
                    StatusBadgeV2(text: "Pipeline", status: .pipeline, isDarkMode: isDarkMode)
                }
            }

            SectionHeaderV2(title: "Progress", subtitle: "Budget Indicators", isDarkMode: isDarkMode)

            GlassPanelV2(variant: .cobalt, isDarkMode: isDarkMode) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Monthly Budget")
                            .font(DesignTokensV2.Typography.body)
                            .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
                        Spacer()
                        Text("$2,450 / $3,000")
                            .font(DesignTokensV2.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(DesignTokensV2.Colors.cardBorder(isDarkMode))

                            RoundedRectangle(cornerRadius: 6)
                                .fill(
                                    LinearGradient(
                                        colors: [DesignTokensV2.Colors.info, DesignTokensV2.Colors.secondary],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geo.size.width * 0.82)
                                .shadow(color: DesignTokensV2.Colors.info.opacity(0.5), radius: 4)
                        }
                    }
                    .frame(height: 10)

                    Text("82% used - $550 remaining")
                        .font(DesignTokensV2.Typography.labelSmall)
                        .foregroundStyle(DesignTokensV2.Colors.warning)
                }
            }
        }
    }
}

struct MetricsCardV2: View {
    let label: String
    let value: String
    let trend: TrendType
    let icon: String
    let color: Color
    var isDarkMode: Bool = true

    enum TrendType {
        case positive, negative, warning, neutral
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(DesignTokensV2.Typography.labelSmall)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                Spacer()

                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 32, height: 32)
                    .background(color.opacity(0.2), in: RoundedRectangle(cornerRadius: 10))
            }

            Text(value)
                .font(DesignTokensV2.Typography.displayMedium)
                .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DesignTokensV2.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(DesignTokensV2.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }
}

struct ButtonV2: View {
    let title: String
    let icon: String
    let style: ButtonStyle
    var isDarkMode: Bool = true

    enum ButtonStyle {
        case primary, secondary
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
            Text(title)
                .font(DesignTokensV2.Typography.label)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            style == .primary
                ? DesignTokensV2.Colors.info
                : DesignTokensV2.Colors.cardBackground(isDarkMode),
            in: Capsule()
        )
        .overlay(
            Capsule()
                .stroke(style == .primary ? Color.clear : DesignTokensV2.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
        .foregroundStyle(style == .primary ? .white : DesignTokensV2.Colors.foreground(isDarkMode))
    }
}

struct StatusBadgeV2: View {
    let text: String
    let status: Status
    var isDarkMode: Bool = true

    enum Status {
        case complete, inProgress, pipeline
    }

    func backgroundColor(_ isDark: Bool) -> Color {
        switch status {
        case .complete: return DesignTokensV2.Colors.positive.opacity(0.3)
        case .inProgress: return DesignTokensV2.Colors.warning.opacity(0.3)
        case .pipeline: return isDark ? Color.white.opacity(0.2) : Color.black.opacity(0.1)
        }
    }

    var body: some View {
        Text(text.uppercased())
            .font(DesignTokensV2.Typography.labelSmall)
            .tracking(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(backgroundColor(isDarkMode), in: Capsule())
            .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
    }
}

// MARK: - Typography Section V2
struct TypographySectionV2: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV2(title: "Type Scale", subtitle: "SF Pro & Rounded", isDarkMode: isDarkMode)

            GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
                Text("DISPLAY")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                VStack(alignment: .leading, spacing: 16) {
                    TypeRowV2(label: "Display XL", sample: "$12,345", font: DesignTokensV2.Typography.displayXL, spec: "56pt Bold Rounded", isDarkMode: isDarkMode)
                    TypeRowV2(label: "Display Large", sample: "$5,280", font: DesignTokensV2.Typography.displayLarge, spec: "42pt Bold Rounded", isDarkMode: isDarkMode)
                    TypeRowV2(label: "Display Medium", sample: "$2,450", font: DesignTokensV2.Typography.displayMedium, spec: "32pt Semibold Rounded", isDarkMode: isDarkMode)
                }
            }

            GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
                Text("HEADERS")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                VStack(alignment: .leading, spacing: 12) {
                    TypeRowV2(label: "H1", sample: "Dashboard", font: DesignTokensV2.Typography.h1, spec: "28pt Bold", isDarkMode: isDarkMode)
                    TypeRowV2(label: "H2", sample: "Monthly Overview", font: DesignTokensV2.Typography.h2, spec: "22pt Semibold", isDarkMode: isDarkMode)
                    TypeRowV2(label: "H3", sample: "Recent Expenses", font: DesignTokensV2.Typography.h3, spec: "18pt Semibold", isDarkMode: isDarkMode)
                }
            }

            GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
                Text("MICROCOPY")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("TOTAL SPENT")
                            .font(DesignTokensV2.Typography.label)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
                        Spacer()
                        Text("11pt Semibold + Tracking")
                            .font(DesignTokensV2.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode).opacity(0.6))
                    }

                    HStack {
                        Text("JAN 15, 2026")
                            .font(DesignTokensV2.Typography.labelSmall)
                            .tracking(1)
                            .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
                        Spacer()
                        Text("10pt Semibold + Tracking")
                            .font(DesignTokensV2.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode).opacity(0.6))
                    }
                }
            }
        }
    }
}

struct TypeRowV2: View {
    let label: String
    let sample: String
    let font: Font
    let spec: String
    var isDarkMode: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(DesignTokensV2.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV2.Colors.info)
                Spacer()
                Text(spec)
                    .font(DesignTokensV2.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode).opacity(0.6))
            }

            Text(sample)
                .font(font)
                .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
        }
    }
}

// MARK: - Icons Section V2
struct IconsSectionV2: View {
    let isDarkMode: Bool

    let categoryIcons = [
        ("Food", "fork.knife", DesignTokensV2.Colors.chartRose),
        ("Transport", "car.fill", DesignTokensV2.Colors.info),
        ("Shopping", "cart.fill", DesignTokensV2.Colors.chartAmber),
        ("Bills", "bolt.fill", DesignTokensV2.Colors.warning),
        ("Health", "heart.fill", DesignTokensV2.Colors.negative),
        ("Savings", "piggybank.fill", DesignTokensV2.Colors.positive)
    ]

    let actionIcons = [
        ("Plus", "plus"),
        ("Edit", "pencil"),
        ("Delete", "trash"),
        ("Share", "square.and.arrow.up"),
        ("Filter", "line.3.horizontal.decrease"),
        ("Search", "magnifyingglass"),
        ("Settings", "gearshape.fill"),
        ("Chart", "chart.pie.fill")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV2(title: "Iconography", subtitle: "SF Symbols", isDarkMode: isDarkMode)

            GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
                Text("CATEGORIES")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(categoryIcons, id: \.0) { name, icon, color in
                        VStack(spacing: 8) {
                            Image(systemName: icon)
                                .font(.title2)
                                .foregroundStyle(color)
                                .frame(width: 48, height: 48)
                                .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))

                            Text(name)
                                .font(DesignTokensV2.Typography.labelSmall)
                                .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
                        }
                    }
                }
            }

            GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
                Text("ACTIONS")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
                    ForEach(actionIcons, id: \.0) { name, icon in
                        VStack(spacing: 6) {
                            Image(systemName: icon)
                                .font(.system(size: 18))
                                .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
                                .frame(width: 40, height: 40)
                                .background(DesignTokensV2.Colors.cardBackground(isDarkMode), in: Circle())

                            Text(name)
                                .font(DesignTokensV2.Typography.labelSmall)
                                .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Forms Section V2
struct FormsSectionV2: View {
    let isDarkMode: Bool
    @State private var textValue = ""
    @State private var amountValue = "125.00"
    @State private var toggleValue = true

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeaderV2(title: "Inputs", subtitle: "Form Elements", isDarkMode: isDarkMode)

            GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
                Text("TEXT FIELDS")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                VStack(spacing: 16) {
                    // Standard Input
                    VStack(alignment: .leading, spacing: 6) {
                        Text("EXPENSE TITLE")
                            .font(DesignTokensV2.Typography.labelSmall)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                        TextField("Enter expense name", text: $textValue)
                            .padding(14)
                            .background(DesignTokensV2.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(DesignTokensV2.Colors.cardBorder(isDarkMode), lineWidth: 1)
                            )
                            .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
                    }

                    // Amount Input
                    VStack(alignment: .leading, spacing: 6) {
                        Text("AMOUNT")
                            .font(DesignTokensV2.Typography.labelSmall)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                        HStack {
                            Text("$")
                                .font(DesignTokensV2.Typography.h2)
                                .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                            TextField("0.00", text: $amountValue)
                                .font(DesignTokensV2.Typography.h2)
                                .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
                        }
                        .padding(14)
                        .background(DesignTokensV2.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(DesignTokensV2.Colors.cardBorder(isDarkMode), lineWidth: 1)
                        )
                    }

                    // Search
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                        TextField("Search expenses...", text: $textValue)
                            .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))
                    }
                    .padding(14)
                    .background(DesignTokensV2.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(DesignTokensV2.Colors.cardBorder(isDarkMode), lineWidth: 1)
                    )
                }
            }

            GlassPanelV2(variant: .graphite, isDarkMode: isDarkMode) {
                Text("CONTROLS")
                    .font(DesignTokensV2.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))

                // Toggle
                HStack {
                    Text("Enable Notifications")
                        .font(DesignTokensV2.Typography.body)
                        .foregroundStyle(DesignTokensV2.Colors.foreground(isDarkMode))

                    Spacer()

                    Toggle("", isOn: $toggleValue)
                        .tint(DesignTokensV2.Colors.info)
                }
                .padding(14)
                .background(DesignTokensV2.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))

                // Category Chips
                Text("CATEGORY SELECTION")
                    .font(DesignTokensV2.Typography.labelSmall)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV2.Colors.muted(isDarkMode))
                    .padding(.top, 8)

                FlowLayoutV2(spacing: 8) {
                    ForEach(["Food", "Transport", "Shopping", "Bills", "Health", "Other"], id: \.self) { cat in
                        Text(cat)
                            .font(DesignTokensV2.Typography.label)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                cat == "Food"
                                    ? DesignTokensV2.Colors.info
                                    : DesignTokensV2.Colors.cardBackground(isDarkMode),
                                in: Capsule()
                            )
                            .overlay(
                                Capsule()
                                    .stroke(cat == "Food" ? Color.clear : DesignTokensV2.Colors.cardBorder(isDarkMode), lineWidth: 1)
                            )
                            .foregroundStyle(cat == "Food" ? .white : DesignTokensV2.Colors.foreground(isDarkMode))
                    }
                }
            }
        }
    }
}

// MARK: - Flow Layout V2
struct FlowLayoutV2: Layout {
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
        DesignSystemV2View()
    }
}
