//
//  DesignSystemV7View.swift
//  SparrowExpenses
//
//  Design System Showcase - Version 7
//  Light mode: brighter take on V6 dark mode. Dark mode: graphite glass panels.
//

import SwiftUI
import Charts

// MARK: - V7 Design Tokens (Graphite Glass)
struct DesignTokensV7 {

    struct Colors {
        static let lightBackgroundGradient = LinearGradient(
            colors: [
                Color(hex: "0B1E4A") ?? .blue,
                Color(hex: "1B4FA8") ?? .blue,
                Color(hex: "2D7FE5") ?? .blue,
                Color(hex: "7BE7FF") ?? .cyan
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static let darkBackgroundGradient = LinearGradient(
            colors: [
                Color(hex: "0A0F1A") ?? .black,
                Color(hex: "141A28") ?? .black,
                Color(hex: "1C2334") ?? .gray,
                Color(hex: "242C3F") ?? .gray
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static func backgroundGradient(_ isDark: Bool) -> LinearGradient {
            isDark ? darkBackgroundGradient : lightBackgroundGradient
        }

        static let foregroundLight = Color(hex: "F7FBFF") ?? .white
        static let foregroundDark = Color(hex: "E8EEF8") ?? .white
        static let mutedLight = Color(hex: "CDE6FF") ?? .cyan
        static let mutedDark = Color(hex: "9AA7BF") ?? .gray

        static func foreground(_ isDark: Bool) -> Color {
            isDark ? foregroundDark : foregroundLight
        }

        static func muted(_ isDark: Bool) -> Color {
            isDark ? mutedDark : mutedLight
        }

        static func cardBackground(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.12) : Color.white.opacity(0.18)
        }

        static func glassBorder(_ isDark: Bool) -> Color {
            isDark ? Color.white.opacity(0.18) : Color.white.opacity(0.4)
        }

        static func glassShadow(_ isDark: Bool) -> Color {
            isDark ? Color.black.opacity(0.55) : Color.black.opacity(0.35)
        }

        static func chartPalette(_ isDark: Bool) -> [Color] {
            if isDark {
                return [
                    Color(hex: "7DD3FC") ?? .cyan,
                    Color(hex: "67E8F9") ?? .cyan,
                    Color(hex: "A78BFA") ?? .purple,
                    Color(hex: "F472B6") ?? .pink,
                    Color(hex: "FBBF24") ?? .yellow,
                    Color(hex: "60A5FA") ?? .blue
                ]
            }
            return [
                Color(hex: "38BDF8") ?? .cyan,
                Color(hex: "34D399") ?? .green,
                Color(hex: "F87171") ?? .red,
                Color(hex: "EC4899") ?? .pink,
                Color(hex: "FBBF24") ?? .yellow,
                Color(hex: "818CF8") ?? .indigo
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
                isDark ? graphiteGradient : lightGradient
            }

            private var graphiteGradient: LinearGradient {
                LinearGradient(
                    colors: [
                        DesignTokensV7.Colors.rgba(18, 23, 34, 0.92),
                        DesignTokensV7.Colors.rgba(26, 33, 49, 0.78)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }

            private var lightGradient: LinearGradient {
                switch self {
                case .graphite:
                    return LinearGradient(
                        colors: [
                            DesignTokensV7.Colors.rgba(16, 40, 92, 0.75),
                            DesignTokensV7.Colors.rgba(32, 86, 164, 0.55)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .aurora:
                    return LinearGradient(
                        colors: [
                            DesignTokensV7.Colors.rgba(34, 150, 206, 0.6),
                            DesignTokensV7.Colors.rgba(90, 210, 255, 0.55),
                            DesignTokensV7.Colors.rgba(123, 172, 255, 0.6)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .midnight:
                    return LinearGradient(
                        colors: [
                            DesignTokensV7.Colors.rgba(86, 140, 255, 0.6),
                            DesignTokensV7.Colors.rgba(60, 210, 225, 0.55),
                            DesignTokensV7.Colors.rgba(248, 143, 209, 0.5)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .cobalt:
                    return LinearGradient(
                        colors: [
                            DesignTokensV7.Colors.rgba(34, 110, 232, 0.6),
                            DesignTokensV7.Colors.rgba(63, 170, 255, 0.55)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .sunset:
                    return LinearGradient(
                        colors: [
                            DesignTokensV7.Colors.rgba(255, 170, 106, 0.6),
                            DesignTokensV7.Colors.rgba(255, 120, 176, 0.55)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                case .rose:
                    return LinearGradient(
                        colors: [
                            DesignTokensV7.Colors.rgba(120, 214, 255, 0.6),
                            DesignTokensV7.Colors.rgba(255, 150, 214, 0.55)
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
        static let displayLarge = Font.system(size: 40, weight: .semibold, design: .rounded)
        static let h1 = Font.system(size: 26, weight: .semibold, design: .rounded)
        static let h2 = Font.system(size: 20, weight: .semibold, design: .default)
        static let body = Font.system(size: 15, weight: .regular, design: .default)
        static let bodySmall = Font.system(size: 13, weight: .regular, design: .default)
        static let label = Font.system(size: 11, weight: .medium, design: .default)
        static let micro = Font.system(size: 9, weight: .semibold, design: .default)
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

// MARK: - Main V7 Design System View
struct DesignSystemV7View: View {
    @State private var selectedSection: SectionV7 = .overview
    @State private var isDarkMode: Bool = false

    enum SectionV7: String, CaseIterable {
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
                Text("Design System V7")
                    .font(.headline)
                    .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))
            }
            ToolbarItem(placement: .primaryAction) {
                ThemeToggleV7(isDarkMode: $isDarkMode)
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    private var backgroundView: some View {
        ZStack {
            DesignTokensV7.Colors.backgroundGradient(isDarkMode)
                .ignoresSafeArea()

            GeometryReader { geo in
                Circle()
                    .fill(Color.white.opacity(isDarkMode ? 0.08 : 0.22))
                    .frame(width: 260, height: 260)
                    .blur(radius: 60)
                    .offset(x: geo.size.width * 0.6, y: geo.size.height * 0.1)

                Circle()
                    .fill(Color(hex: "7DD3FC")?.opacity(isDarkMode ? 0.14 : 0.35) ?? .cyan.opacity(0.25))
                    .frame(width: 230, height: 230)
                    .blur(radius: 70)
                    .offset(x: -40, y: geo.size.height * 0.55)

                Circle()
                    .fill(Color(hex: "A78BFA")?.opacity(isDarkMode ? 0.12 : 0.3) ?? .purple.opacity(0.2))
                    .frame(width: 210, height: 210)
                    .blur(radius: 70)
                    .offset(x: geo.size.width * 0.3, y: geo.size.height * 0.8)
            }
            .ignoresSafeArea()
        }
    }

    private var headerSection: some View {
        GlassPanelV7(isDarkMode: isDarkMode, variant: .graphite) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("SPARROW GLASS")
                        .font(DesignTokensV7.Typography.label)
                        .tracking(3)
                        .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode))

                    Text("Graphite Mode")
                        .font(DesignTokensV7.Typography.h1)
                        .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))

                    Text("Brightened sky gradients in light mode. Deep graphite glass for dark.")
                        .font(DesignTokensV7.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("VERSION")
                        .font(DesignTokensV7.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode))

                    Text("7.0")
                        .font(DesignTokensV7.Typography.displayLarge)
                        .foregroundStyle(
                            LinearGradient(
                                colors: DesignTokensV7.Colors.chartPalette(isDarkMode).prefix(2).map { $0 },
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                }
            }

            HStack(spacing: 10) {
                FeatureBadgeV7(text: "Graphite Glass", icon: "square.stack.3d.up", isDarkMode: isDarkMode)
                FeatureBadgeV7(text: "Sky Bright", icon: "sun.max.fill", isDarkMode: isDarkMode)
                FeatureBadgeV7(text: "High Contrast", icon: "circle.lefthalf.filled", isDarkMode: isDarkMode)
                Spacer()
            }
        }
        .padding()
    }

    private var sectionTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SectionV7.allCases, id: \.self) { section in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedSection = section
                        }
                    } label: {
                        Text(section.rawValue)
                            .font(DesignTokensV7.Typography.label)
                            .tracking(1)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background {
                                Capsule()
                                    .fill(Color.white.opacity(selectedSection == section ? 0.75 : 0.18))
                            }
                            .overlay(
                                Capsule()
                                    .stroke(DesignTokensV7.Colors.glassBorder(isDarkMode), lineWidth: 1)
                            )
                            .foregroundStyle(
                                selectedSection == section
                                    ? DesignTokensV7.Colors.foregroundLight
                                    : DesignTokensV7.Colors.foreground(isDarkMode)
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
            OverviewSectionV7(isDarkMode: isDarkMode)
        case .panels:
            PanelsSectionV7(isDarkMode: isDarkMode)
        case .components:
            ComponentsSectionV7(isDarkMode: isDarkMode)
        case .charts:
            ChartsSectionV7(isDarkMode: isDarkMode)
        case .forms:
            FormsSectionV7(isDarkMode: isDarkMode)
        }
    }
}

// MARK: - Reusable Elements
struct GlassPanelV7<Content: View>: View {
    let isDarkMode: Bool
    let variant: DesignTokensV7.Colors.PanelVariant?
    let content: Content

    init(isDarkMode: Bool, variant: DesignTokensV7.Colors.PanelVariant? = nil, @ViewBuilder content: () -> Content) {
        self.isDarkMode = isDarkMode
        self.variant = variant
        self.content = content()
    }

    var body: some View {
        content
            .padding(DesignTokensV7.Spacing.lg)
            .background(
                RoundedRectangle(cornerRadius: DesignTokensV7.Radius.lg)
                    .fill(AnyShapeStyle(variant?.gradient(isDark: isDarkMode) ?? LinearGradient(colors: [DesignTokensV7.Colors.cardBackground(isDarkMode)], startPoint: .top, endPoint: .bottom)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokensV7.Radius.lg)
                    .stroke(DesignTokensV7.Colors.glassBorder(isDarkMode), lineWidth: 1)
            )
            .shadow(color: DesignTokensV7.Colors.glassShadow(isDarkMode), radius: 18, x: 0, y: 12)
    }
}

struct FeatureBadgeV7: View {
    let text: String
    let icon: String
    let isDarkMode: Bool

    var body: some View {
        Label(text, systemImage: icon)
            .font(DesignTokensV7.Typography.label)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.white.opacity(isDarkMode ? 0.18 : 0.7), in: Capsule())
            .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))
    }
}

struct ThemeToggleV7: View {
    @Binding var isDarkMode: Bool

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                isDarkMode.toggle()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill")
                Text(isDarkMode ? "Graphite" : "Bright")
                    .font(.caption)
                    .fontWeight(.semibold)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.white.opacity(isDarkMode ? 0.2 : 0.7), in: Capsule())
            .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))
        }
    }
}

// MARK: - Sections
struct OverviewSectionV7: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(spacing: 16) {
            SectionHeaderV7(title: "Overview", subtitle: "Brighter sky + graphite glass", isDarkMode: isDarkMode)

            GlassPanelV7(isDarkMode: isDarkMode, variant: .cobalt) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Design Principles")
                        .font(DesignTokensV7.Typography.h2)
                        .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))

                    Text("Light mode inherits V6's dark sky, brightened for clarity. Dark mode shifts to graphite glass.")
                        .font(DesignTokensV7.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode))

                    HStack(spacing: 12) {
                        OverviewMetricV7(title: "Surface", value: "Graphite", isDarkMode: isDarkMode)
                        OverviewMetricV7(title: "Light", value: "Bright Sky", isDarkMode: isDarkMode)
                        OverviewMetricV7(title: "Contrast", value: "High", isDarkMode: isDarkMode)
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom, 16)
    }
}

struct OverviewMetricV7: View {
    let title: String
    let value: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(DesignTokensV7.Typography.label)
                .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode))

            Text(value)
                .font(DesignTokensV7.Typography.h2)
                .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct PanelsSectionV7: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(spacing: 16) {
            SectionHeaderV7(title: "Panels", subtitle: "Graphite glass system", isDarkMode: isDarkMode)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(DesignTokensV7.Colors.PanelVariant.allCases, id: \.self) { variant in
                    GlassPanelV7(isDarkMode: isDarkMode, variant: variant) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(variant.rawValue)
                                .font(DesignTokensV7.Typography.h2)
                                .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))

                            Text(isDarkMode ? "Graphite panel" : "Sky panel")
                                .font(DesignTokensV7.Typography.bodySmall)
                                .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode))
                        }
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom, 16)
    }
}

struct ComponentsSectionV7: View {
    let isDarkMode: Bool

    var body: some View {
        VStack(spacing: 16) {
            SectionHeaderV7(title: "Components", subtitle: "Buttons and pills", isDarkMode: isDarkMode)

            GlassPanelV7(isDarkMode: isDarkMode) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Primary Actions")
                        .font(DesignTokensV7.Typography.h2)
                        .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))

                    HStack(spacing: 12) {
                        ActionButtonV7(text: "Sync", icon: "arrow.triangle.2.circlepath", isPrimary: true, isDarkMode: isDarkMode)
                        ActionButtonV7(text: "Export", icon: "square.and.arrow.up", isPrimary: false, isDarkMode: isDarkMode)
                    }

                    HStack(spacing: 8) {
                        StatusPillV7(text: "On Track", color: DesignTokensV7.Colors.chartPalette(isDarkMode)[1], isDarkMode: isDarkMode)
                        StatusPillV7(text: "Alert", color: DesignTokensV7.Colors.chartPalette(isDarkMode)[2], isDarkMode: isDarkMode)
                        StatusPillV7(text: "Focus", color: DesignTokensV7.Colors.chartPalette(isDarkMode)[0], isDarkMode: isDarkMode)
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom, 16)
    }
}

struct ChartsSectionV7: View {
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
            SectionHeaderV7(title: "Charts", subtitle: "Graphite grid + neon line", isDarkMode: isDarkMode)

            GlassPanelV7(isDarkMode: isDarkMode) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Monthly Spend")
                        .font(DesignTokensV7.Typography.h2)
                        .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))

                    Chart {
                        ForEach(data, id: \.0) { entry in
                            BarMark(
                                x: .value("Month", entry.0),
                                y: .value("Spend", entry.1)
                            )
                            .foregroundStyle(DesignTokensV7.Colors.chartPalette(isDarkMode)[0])
                            LineMark(
                                x: .value("Month", entry.0),
                                y: .value("Spend", entry.1)
                            )
                            .foregroundStyle(DesignTokensV7.Colors.chartPalette(isDarkMode)[3])
                            .interpolationMethod(.catmullRom)
                            .symbol(.circle)
                        }
                    }
                    .chartXAxis {
                        AxisMarks { _ in
                            AxisValueLabel()
                                .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode))
                        }
                    }
                    .chartYAxis {
                        AxisMarks { _ in
                            AxisValueLabel()
                                .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode))
                            AxisGridLine()
                                .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode).opacity(0.25))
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

struct FormsSectionV7: View {
    let isDarkMode: Bool
    @State private var name = ""
    @State private var amount = ""
    @State private var category = "Travel"

    var body: some View {
        VStack(spacing: 16) {
            SectionHeaderV7(title: "Forms", subtitle: "Glass fields with graphite trim", isDarkMode: isDarkMode)

            GlassPanelV7(isDarkMode: isDarkMode) {
                VStack(alignment: .leading, spacing: 14) {
                    Text("New Expense")
                        .font(DesignTokensV7.Typography.h2)
                        .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))

                    GlassTextFieldV7(title: "Vendor", text: $name, isDarkMode: isDarkMode)
                    GlassTextFieldV7(title: "Amount", text: $amount, isDarkMode: isDarkMode, keyboardType: .decimalPad)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Category")
                            .font(DesignTokensV7.Typography.label)
                            .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode))

                        Picker("Category", selection: $category) {
                            Text("Travel").tag("Travel")
                            Text("Food").tag("Food")
                            Text("Supplies").tag("Supplies")
                        }
                        .pickerStyle(.segmented)
                    }

                    ActionButtonV7(text: "Save Expense", icon: "sparkles", isPrimary: true, isDarkMode: isDarkMode)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom, 16)
    }
}

// MARK: - UI Pieces
struct SectionHeaderV7: View {
    let title: String
    let subtitle: String
    let isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(DesignTokensV7.Typography.h1)
                .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))
            Text(subtitle)
                .font(DesignTokensV7.Typography.bodySmall)
                .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode))
        }
        .padding(.horizontal)
    }
}

struct ActionButtonV7: View {
    let text: String
    let icon: String
    let isPrimary: Bool
    let isDarkMode: Bool

    var body: some View {
        Label(text, systemImage: icon)
            .font(DesignTokensV7.Typography.body)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: DesignTokensV7.Radius.md)
                    .fill(Color.white.opacity(isPrimary ? 0.85 : 0.18))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokensV7.Radius.md)
                    .stroke(DesignTokensV7.Colors.glassBorder(isDarkMode), lineWidth: 1)
            )
            .foregroundStyle(isPrimary ? DesignTokensV7.Colors.foregroundLight : DesignTokensV7.Colors.foreground(isDarkMode))
    }
}

struct StatusPillV7: View {
    let text: String
    let color: Color
    let isDarkMode: Bool

    var body: some View {
        Text(text)
            .font(DesignTokensV7.Typography.label)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(color.opacity(isDarkMode ? 0.22 : 0.35), in: Capsule())
            .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))
    }
}

struct GlassTextFieldV7: View {
    let title: String
    @Binding var text: String
    let isDarkMode: Bool
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(DesignTokensV7.Typography.label)
                .foregroundStyle(DesignTokensV7.Colors.muted(isDarkMode))
            TextField("", text: $text)
                .keyboardType(keyboardType)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: DesignTokensV7.Radius.md)
                        .fill(Color.white.opacity(isDarkMode ? 0.1 : 0.28))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokensV7.Radius.md)
                        .stroke(DesignTokensV7.Colors.glassBorder(isDarkMode), lineWidth: 1)
                )
                .foregroundStyle(DesignTokensV7.Colors.foreground(isDarkMode))
        }
    }
}

#Preview {
    DesignSystemV7View()
}
