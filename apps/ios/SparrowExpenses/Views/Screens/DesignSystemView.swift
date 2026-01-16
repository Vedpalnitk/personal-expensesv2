//
//  DesignSystemView.swift
//  SparrowExpenses
//
//  Design System Showcase - Version 1
//  Created for client approval
//

import SwiftUI

// MARK: - Design Tokens
struct DesignTokens {
    // MARK: Colors
    struct Colors {
        // Primary Palette
        static let primary = Color("Primary", bundle: nil)
        static let primaryFallback = Color(hex: "007AFF") ?? .blue

        // Semantic Colors
        static let expense = Color(hex: "FF6B6B") ?? .red
        static let income = Color(hex: "4ECDC4") ?? .green
        static let savings = Color(hex: "45B7D1") ?? .blue
        static let warning = Color(hex: "FFEAA7") ?? .yellow

        // Category Colors
        static let categoryColors: [(name: String, color: Color)] = [
            ("Coral", Color(hex: "FF6B6B") ?? .red),
            ("Teal", Color(hex: "4ECDC4") ?? .teal),
            ("Sky", Color(hex: "45B7D1") ?? .blue),
            ("Sage", Color(hex: "96CEB4") ?? .green),
            ("Honey", Color(hex: "FFEAA7") ?? .yellow),
            ("Lavender", Color(hex: "DDA0DD") ?? .purple),
            ("Ocean", Color(hex: "74B9FF") ?? .cyan),
            ("Violet", Color(hex: "A29BFE") ?? .indigo),
            ("Mint", Color(hex: "55EFC4") ?? .mint),
            ("Slate", Color(hex: "636E72") ?? .gray)
        ]

        // Neutral Palette
        static let backgroundPrimary = Color(.systemBackground)
        static let backgroundSecondary = Color(.secondarySystemBackground)
        static let backgroundTertiary = Color(.tertiarySystemBackground)
        static let textPrimary = Color(.label)
        static let textSecondary = Color(.secondaryLabel)
        static let textTertiary = Color(.tertiaryLabel)
    }

    // MARK: Typography
    struct Typography {
        static let largeTitle = Font.largeTitle.weight(.bold)
        static let title1 = Font.title.weight(.bold)
        static let title2 = Font.title2.weight(.semibold)
        static let title3 = Font.title3.weight(.semibold)
        static let headline = Font.headline
        static let body = Font.body
        static let callout = Font.callout
        static let subheadline = Font.subheadline
        static let footnote = Font.footnote
        static let caption1 = Font.caption
        static let caption2 = Font.caption2

        // Custom Display
        static let displayLarge = Font.system(size: 48, weight: .bold, design: .rounded)
        static let displayMedium = Font.system(size: 36, weight: .bold, design: .rounded)
        static let displaySmall = Font.system(size: 28, weight: .bold, design: .rounded)
        static let moneyLarge = Font.system(size: 42, weight: .bold, design: .rounded)
        static let moneyMedium = Font.system(size: 32, weight: .semibold, design: .rounded)
        static let moneySmall = Font.system(size: 24, weight: .medium, design: .rounded)
    }

    // MARK: Spacing
    struct Spacing {
        static let xxxs: CGFloat = 2
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
        static let xxxl: CGFloat = 64
    }

    // MARK: Radius
    struct Radius {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        static let full: CGFloat = 999
    }
}

// MARK: - Main Design System View
struct DesignSystemView: View {
    @State private var selectedSection: DesignSection = .overview
    @State private var isDarkMode: Bool = false
    @State private var showModeChangeAnimation: Bool = false

    enum DesignSection: String, CaseIterable {
        case overview = "Overview"
        case typography = "Typography"
        case colors = "Colors"
        case components = "Components"
        case icons = "Iconography"
        case forms = "Form Elements"
        case spacing = "Spacing"
        case motion = "Motion"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header
                designHeader

                // Section Picker
                sectionPicker

                // Content
                Group {
                    switch selectedSection {
                    case .overview:
                        OverviewSection()
                    case .typography:
                        TypographySection()
                    case .colors:
                        ColorsSection()
                    case .components:
                        ComponentsSection()
                    case .icons:
                        IconographySection()
                    case .forms:
                        FormElementsSection()
                    case .spacing:
                        SpacingSection()
                    case .motion:
                        MotionSection()
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 40)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Design System")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                DarkModeToggleButton(isDarkMode: $isDarkMode)
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    private var designHeader: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("PENNYWISE")
                        .font(.caption)
                        .fontWeight(.bold)
                        .tracking(2)
                        .foregroundStyle(.secondary)

                    Text("Design System")
                        .font(.title)
                        .fontWeight(.bold)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("VERSION")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Text("1.0")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(.blue)
                }
            }

            HStack {
                Label("Draft", systemImage: "pencil.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)

                Spacer()

                Text("January 2026")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .padding()
    }

    private var sectionPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(DesignSection.allCases, id: \.self) { section in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedSection = section
                        }
                    } label: {
                        Text(section.rawValue)
                            .font(.subheadline)
                            .fontWeight(selectedSection == section ? .semibold : .regular)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                selectedSection == section ? Color.blue : Color(.tertiarySystemFill),
                                in: Capsule()
                            )
                            .foregroundStyle(selectedSection == section ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom)
    }
}

// MARK: - Overview Section
struct OverviewSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SectionHeader(
                title: "Design Philosophy",
                subtitle: "Our guiding principles"
            )

            VStack(spacing: 16) {
                DesignPrincipleCard(
                    icon: "eye",
                    title: "Clarity",
                    description: "Financial data should be instantly understandable. We use clear hierarchy and purposeful use of color."
                )

                DesignPrincipleCard(
                    icon: "hand.tap",
                    title: "Effortless",
                    description: "Adding expenses should take seconds, not minutes. Every interaction is optimized for speed."
                )

                DesignPrincipleCard(
                    icon: "sparkles",
                    title: "Delight",
                    description: "Managing money shouldn't feel like a chore. Subtle animations and thoughtful details create joy."
                )

                DesignPrincipleCard(
                    icon: "lock.shield",
                    title: "Trust",
                    description: "Your financial data is sensitive. Our design conveys security and reliability at every touchpoint."
                )
            }

            SectionHeader(
                title: "App Identity",
                subtitle: "Brand elements"
            )

            HStack(spacing: 16) {
                // App Icon Preview
                VStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "007AFF") ?? .blue, Color(hex: "5856D6") ?? .purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 80, height: 80)
                        .overlay {
                            Image(systemName: "dollarsign.circle.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.white)
                        }

                    Text("App Icon")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Pennywise")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Personal Expense Tracker")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("Smart spending starts here")
                        .font(.caption)
                        .italic()
                        .foregroundStyle(.tertiary)
                }

                Spacer()
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

// MARK: - Typography Section
struct TypographySection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SectionHeader(
                title: "Typography Scale",
                subtitle: "SF Pro & SF Pro Rounded"
            )

            VStack(alignment: .leading, spacing: 20) {
                // Display Styles
                Group {
                    TypographyRow(
                        label: "Display Large",
                        sample: "$12,345",
                        font: DesignTokens.Typography.displayLarge,
                        specs: "48pt / Bold / Rounded"
                    )

                    TypographyRow(
                        label: "Display Medium",
                        sample: "$8,250",
                        font: DesignTokens.Typography.displayMedium,
                        specs: "36pt / Bold / Rounded"
                    )

                    TypographyRow(
                        label: "Money Large",
                        sample: "$2,499.00",
                        font: DesignTokens.Typography.moneyLarge,
                        specs: "42pt / Bold / Rounded"
                    )
                }

                Divider()

                // System Styles
                Group {
                    TypographyRow(
                        label: "Large Title",
                        sample: "Dashboard",
                        font: DesignTokens.Typography.largeTitle,
                        specs: "34pt / Bold"
                    )

                    TypographyRow(
                        label: "Title 1",
                        sample: "Expenses",
                        font: DesignTokens.Typography.title1,
                        specs: "28pt / Bold"
                    )

                    TypographyRow(
                        label: "Title 2",
                        sample: "Categories",
                        font: DesignTokens.Typography.title2,
                        specs: "22pt / Semibold"
                    )

                    TypographyRow(
                        label: "Title 3",
                        sample: "Recent Activity",
                        font: DesignTokens.Typography.title3,
                        specs: "20pt / Semibold"
                    )
                }

                Divider()

                Group {
                    TypographyRow(
                        label: "Headline",
                        sample: "Monthly Budget",
                        font: DesignTokens.Typography.headline,
                        specs: "17pt / Semibold"
                    )

                    TypographyRow(
                        label: "Body",
                        sample: "Track your daily expenses",
                        font: DesignTokens.Typography.body,
                        specs: "17pt / Regular"
                    )

                    TypographyRow(
                        label: "Callout",
                        sample: "Tap to add expense",
                        font: DesignTokens.Typography.callout,
                        specs: "16pt / Regular"
                    )

                    TypographyRow(
                        label: "Subheadline",
                        sample: "Last updated today",
                        font: DesignTokens.Typography.subheadline,
                        specs: "15pt / Regular"
                    )

                    TypographyRow(
                        label: "Footnote",
                        sample: "All amounts in USD",
                        font: DesignTokens.Typography.footnote,
                        specs: "13pt / Regular"
                    )

                    TypographyRow(
                        label: "Caption",
                        sample: "JAN 15, 2026",
                        font: DesignTokens.Typography.caption1,
                        specs: "12pt / Regular"
                    )
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

// MARK: - Colors Section
struct ColorsSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SectionHeader(
                title: "Color Palette",
                subtitle: "Semantic & category colors"
            )

            // Semantic Colors
            VStack(alignment: .leading, spacing: 12) {
                Text("SEMANTIC COLORS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                HStack(spacing: 12) {
                    ColorSwatch(name: "Expense", color: DesignTokens.Colors.expense, hex: "FF6B6B")
                    ColorSwatch(name: "Income", color: DesignTokens.Colors.income, hex: "4ECDC4")
                    ColorSwatch(name: "Savings", color: DesignTokens.Colors.savings, hex: "45B7D1")
                    ColorSwatch(name: "Warning", color: DesignTokens.Colors.warning, hex: "FFEAA7")
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

            // Category Colors
            VStack(alignment: .leading, spacing: 12) {
                Text("CATEGORY PALETTE")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 16) {
                    ForEach(DesignTokens.Colors.categoryColors, id: \.name) { item in
                        VStack(spacing: 4) {
                            Circle()
                                .fill(item.color)
                                .frame(width: 44, height: 44)

                            Text(item.name)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

            // Neutral Colors
            VStack(alignment: .leading, spacing: 12) {
                Text("NEUTRAL PALETTE")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                VStack(spacing: 8) {
                    NeutralColorRow(name: "Background Primary", color: DesignTokens.Colors.backgroundPrimary)
                    NeutralColorRow(name: "Background Secondary", color: DesignTokens.Colors.backgroundSecondary)
                    NeutralColorRow(name: "Background Tertiary", color: DesignTokens.Colors.backgroundTertiary)

                    Divider()

                    NeutralColorRow(name: "Text Primary", color: DesignTokens.Colors.textPrimary, isText: true)
                    NeutralColorRow(name: "Text Secondary", color: DesignTokens.Colors.textSecondary, isText: true)
                    NeutralColorRow(name: "Text Tertiary", color: DesignTokens.Colors.textTertiary, isText: true)
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

// MARK: - Components Section
struct ComponentsSection: View {
    @State private var showingSampleSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SectionHeader(
                title: "Component Library",
                subtitle: "Reusable UI elements"
            )

            // Buttons
            VStack(alignment: .leading, spacing: 16) {
                Text("BUTTONS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                HStack(spacing: 12) {
                    Button {} label: {
                        Text("Primary")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.blue, in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(.white)
                    }

                    Button {} label: {
                        Text("Secondary")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(.primary)
                    }
                }

                HStack(spacing: 12) {
                    Button {} label: {
                        Label("Add", systemImage: "plus")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.green, in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(.white)
                    }

                    Button {} label: {
                        Label("Delete", systemImage: "trash")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.red.opacity(0.2), in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(.red)
                    }
                }

                // Icon Buttons
                HStack(spacing: 16) {
                    ForEach(["plus", "pencil", "trash", "square.and.arrow.up", "ellipsis"], id: \.self) { icon in
                        Button {} label: {
                            Image(systemName: icon)
                                .font(.body)
                                .frame(width: 44, height: 44)
                                .background(Color(.tertiarySystemFill), in: Circle())
                        }
                    }
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

            // Cards
            VStack(alignment: .leading, spacing: 16) {
                Text("CARDS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                // Summary Card
                VStack(spacing: 8) {
                    Text("This Month")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("$2,450.00")
                        .font(DesignTokens.Typography.moneyLarge)

                    Text("Total Spent")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .background(
                    LinearGradient(
                        colors: [Color.blue.opacity(0.25), Color.purple.opacity(0.2)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 20)
                )

                // Expense Row Card
                HStack(spacing: 12) {
                    Circle()
                        .fill(DesignTokens.Colors.expense.opacity(0.2))
                        .frame(width: 44, height: 44)
                        .overlay {
                            Image(systemName: "fork.knife")
                                .foregroundStyle(DesignTokens.Colors.expense)
                        }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Dinner at Nobu")
                            .font(.body)
                            .fontWeight(.medium)

                        Text("Food & Dining")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("$125.00")
                            .font(.body)
                            .fontWeight(.semibold)

                        Text("Today")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

                // Category Card
                HStack(spacing: 12) {
                    Image(systemName: "cart.fill")
                        .font(.title2)
                        .foregroundStyle(DesignTokens.Colors.savings)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Shopping")
                            .font(.body)

                        Text("12 expenses")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Text("$890.00")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

            // Progress & Stats
            VStack(alignment: .leading, spacing: 16) {
                Text("PROGRESS & STATS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                // Budget Progress
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Monthly Budget")
                            .font(.subheadline)
                        Spacer()
                        Text("$2,450 / $3,000")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color(.tertiarySystemFill))

                            RoundedRectangle(cornerRadius: 6)
                                .fill(
                                    LinearGradient(
                                        colors: [.blue, .purple],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geometry.size.width * 0.82)
                        }
                    }
                    .frame(height: 12)

                    Text("82% of budget used")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // Stat Pills
                HStack(spacing: 8) {
                    StatPill(value: "32", label: "Expenses", color: .blue)
                    StatPill(value: "8", label: "Categories", color: .purple)
                    StatPill(value: "-12%", label: "vs Last Month", color: .green)
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

// MARK: - Iconography Section
struct IconographySection: View {
    let categoryIcons = [
        ("Food & Dining", "fork.knife"),
        ("Transportation", "car.fill"),
        ("Shopping", "cart.fill"),
        ("Entertainment", "tv.fill"),
        ("Bills", "bolt.fill"),
        ("Healthcare", "cross.case.fill"),
        ("Travel", "airplane"),
        ("Education", "book.fill"),
        ("Groceries", "basket.fill"),
        ("Fitness", "figure.run"),
        ("Subscriptions", "repeat"),
        ("Other", "ellipsis.circle.fill")
    ]

    let actionIcons = [
        ("Add", "plus"),
        ("Edit", "pencil"),
        ("Delete", "trash"),
        ("Share", "square.and.arrow.up"),
        ("Search", "magnifyingglass"),
        ("Filter", "line.3.horizontal.decrease"),
        ("Sort", "arrow.up.arrow.down"),
        ("Settings", "gearshape.fill"),
        ("Camera", "camera.fill"),
        ("Photo", "photo"),
        ("Chart", "chart.pie.fill"),
        ("Calendar", "calendar")
    ]

    let navIcons = [
        ("Dashboard", "house.fill"),
        ("Expenses", "list.bullet.rectangle.fill"),
        ("Analytics", "chart.pie.fill"),
        ("Settings", "gearshape.fill"),
        ("Profile", "person.fill"),
        ("Notifications", "bell.fill")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SectionHeader(
                title: "Iconography",
                subtitle: "SF Symbols library"
            )

            // Category Icons
            VStack(alignment: .leading, spacing: 12) {
                Text("CATEGORY ICONS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
                    ForEach(categoryIcons, id: \.0) { item in
                        VStack(spacing: 6) {
                            Image(systemName: item.1)
                                .font(.title2)
                                .frame(width: 44, height: 44)
                                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))

                            Text(item.0)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

            // Action Icons
            VStack(alignment: .leading, spacing: 12) {
                Text("ACTION ICONS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 16) {
                    ForEach(actionIcons, id: \.0) { item in
                        VStack(spacing: 6) {
                            Image(systemName: item.1)
                                .font(.body)
                                .frame(width: 36, height: 36)
                                .background(Color.blue.opacity(0.2), in: Circle())
                                .foregroundStyle(.blue)

                            Text(item.0)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

            // Navigation Icons
            VStack(alignment: .leading, spacing: 12) {
                Text("NAVIGATION ICONS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                HStack(spacing: 0) {
                    ForEach(navIcons.prefix(4), id: \.0) { item in
                        VStack(spacing: 4) {
                            Image(systemName: item.1)
                                .font(.title3)

                            Text(item.0)
                                .font(.caption2)
                        }
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(item.0 == "Dashboard" ? .blue : .secondary)
                    }
                }
                .padding(.vertical, 8)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

// MARK: - Form Elements Section
struct FormElementsSection: View {
    @State private var textFieldValue = ""
    @State private var amountValue = "125.00"
    @State private var toggleValue = true
    @State private var selectedOption = "Monthly"
    @State private var sliderValue: Double = 0.65
    @State private var selectedDate = Date()

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SectionHeader(
                title: "Form Elements",
                subtitle: "Input components"
            )

            // Text Fields
            VStack(alignment: .leading, spacing: 16) {
                Text("TEXT INPUTS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                VStack(spacing: 12) {
                    // Standard Text Field
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Expense Title")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        TextField("Enter expense name", text: $textFieldValue)
                            .padding()
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
                    }

                    // Amount Field
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Amount")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        HStack {
                            Text("$")
                                .foregroundStyle(.secondary)
                            TextField("0.00", text: $amountValue)
                                .font(.title2)
                                .fontWeight(.semibold)
                        }
                        .padding()
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
                    }

                    // Search Field
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)

                        TextField("Search expenses...", text: $textFieldValue)
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

            // Toggles & Pickers
            VStack(alignment: .leading, spacing: 16) {
                Text("TOGGLES & PICKERS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                // Toggle
                Toggle("Enable Notifications", isOn: $toggleValue)
                    .padding()
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))

                // Segmented Picker
                VStack(alignment: .leading, spacing: 4) {
                    Text("Budget Period")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Picker("Period", selection: $selectedOption) {
                        Text("Weekly").tag("Weekly")
                        Text("Monthly").tag("Monthly")
                        Text("Yearly").tag("Yearly")
                    }
                    .pickerStyle(.segmented)
                }

                // Date Picker
                DatePicker(
                    "Expense Date",
                    selection: $selectedDate,
                    displayedComponents: .date
                )
                .padding()
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))

                // Slider
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Budget Allocation")
                            .font(.subheadline)
                        Spacer()
                        Text("\(Int(sliderValue * 100))%")
                            .font(.subheadline)
                            .foregroundStyle(.blue)
                    }

                    Slider(value: $sliderValue)
                        .tint(.blue)
                }
                .padding()
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

            // Selection
            VStack(alignment: .leading, spacing: 16) {
                Text("SELECTION")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                // Chips
                VStack(alignment: .leading, spacing: 8) {
                    Text("Category Selection")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    FlowLayout(spacing: 8) {
                        ForEach(["Food", "Transport", "Shopping", "Bills", "Health", "Other"], id: \.self) { category in
                            Text(category)
                                .font(.subheadline)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(
                                    category == "Food" ? Color.blue : Color(.tertiarySystemFill),
                                    in: Capsule()
                                )
                                .foregroundStyle(category == "Food" ? .white : .primary)
                        }
                    }
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

// MARK: - Spacing Section
struct SpacingSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SectionHeader(
                title: "Spacing System",
                subtitle: "Consistent spacing scale"
            )

            VStack(alignment: .leading, spacing: 16) {
                Text("SPACING SCALE")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                VStack(spacing: 12) {
                    SpacingRow(name: "xxxs", value: DesignTokens.Spacing.xxxs)
                    SpacingRow(name: "xxs", value: DesignTokens.Spacing.xxs)
                    SpacingRow(name: "xs", value: DesignTokens.Spacing.xs)
                    SpacingRow(name: "sm", value: DesignTokens.Spacing.sm)
                    SpacingRow(name: "md", value: DesignTokens.Spacing.md)
                    SpacingRow(name: "lg", value: DesignTokens.Spacing.lg)
                    SpacingRow(name: "xl", value: DesignTokens.Spacing.xl)
                    SpacingRow(name: "xxl", value: DesignTokens.Spacing.xxl)
                    SpacingRow(name: "xxxl", value: DesignTokens.Spacing.xxxl)
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 16) {
                Text("CORNER RADIUS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                HStack(spacing: 16) {
                    RadiusPreview(name: "xs", radius: DesignTokens.Radius.xs)
                    RadiusPreview(name: "sm", radius: DesignTokens.Radius.sm)
                    RadiusPreview(name: "md", radius: DesignTokens.Radius.md)
                    RadiusPreview(name: "lg", radius: DesignTokens.Radius.lg)
                    RadiusPreview(name: "xl", radius: DesignTokens.Radius.xl)
                }

                HStack(spacing: 16) {
                    VStack(spacing: 4) {
                        Circle()
                            .fill(Color.blue.opacity(0.3))
                            .frame(width: 50, height: 50)
                        Text("full")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 4) {
                        Capsule()
                            .fill(Color.blue.opacity(0.3))
                            .frame(width: 80, height: 32)
                        Text("capsule")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

// MARK: - Motion Section
struct MotionSection: View {
    @State private var isAnimating = false
    @State private var showCard = true

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SectionHeader(
                title: "Motion & Animation",
                subtitle: "Interaction feedback"
            )

            VStack(alignment: .leading, spacing: 16) {
                Text("TRANSITIONS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                // Scale Animation
                VStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            isAnimating.toggle()
                        }
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                                .scaleEffect(isAnimating ? 1.2 : 1.0)

                            Text("Tap for spring animation")
                                .font(.subheadline)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.blue.opacity(0.2), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)

                    // Slide Animation
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            showCard.toggle()
                        }
                    } label: {
                        Text("Toggle card visibility")
                            .font(.subheadline)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)

                    if showCard {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                            Text("Expense saved successfully!")
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.green.opacity(0.2), in: RoundedRectangle(cornerRadius: 12))
                        .transition(.asymmetric(
                            insertion: .scale.combined(with: .opacity),
                            removal: .opacity
                        ))
                    }
                }

                // Loading States
                VStack(alignment: .leading, spacing: 8) {
                    Text("Loading States")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 24) {
                        VStack(spacing: 8) {
                            ProgressView()
                                .scaleEffect(1.2)
                            Text("Spinner")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }

                        VStack(spacing: 8) {
                            ProgressView(value: 0.65)
                                .frame(width: 60)
                            Text("Progress")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }

                        VStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(.tertiarySystemFill))
                                .frame(width: 60, height: 20)
                                .shimmering()
                            Text("Skeleton")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

            // Animation Curves
            VStack(alignment: .leading, spacing: 12) {
                Text("EASING CURVES")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                VStack(spacing: 8) {
                    AnimationCurveRow(name: "easeInOut", description: "Default - smooth start and end")
                    AnimationCurveRow(name: "spring", description: "Bouncy - buttons, cards")
                    AnimationCurveRow(name: "linear", description: "Constant - progress bars")
                    AnimationCurveRow(name: "easeOut", description: "Quick start - entry animations")
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

// MARK: - Supporting Views

struct SectionHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.title2)
                .fontWeight(.bold)

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 8)
    }
}

struct DesignPrincipleCard: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)

                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct TypographyRow: View {
    let label: String
    let sample: String
    let font: Font
    let specs: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Text(specs)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            Text(sample)
                .font(font)
        }
    }
}

struct ColorSwatch: View {
    let name: String
    let color: Color
    let hex: String

    var body: some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 10)
                .fill(color)
                .frame(height: 60)

            Text(name)
                .font(.caption)
                .fontWeight(.medium)

            Text("#\(hex)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospaced()
        }
        .frame(maxWidth: .infinity)
    }
}

struct NeutralColorRow: View {
    let name: String
    let color: Color
    var isText: Bool = false

    var body: some View {
        HStack {
            if isText {
                Text("Aa")
                    .font(.headline)
                    .foregroundStyle(color)
                    .frame(width: 40, height: 28)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 6))
            } else {
                RoundedRectangle(cornerRadius: 6)
                    .fill(color)
                    .frame(width: 40, height: 28)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color(.separator), lineWidth: 1)
                    )
            }

            Text(name)
                .font(.subheadline)

            Spacer()
        }
    }
}

struct StatPill: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline)
                .foregroundStyle(color)

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(color.opacity(0.18), in: RoundedRectangle(cornerRadius: 10))
    }
}

struct SpacingRow: View {
    let name: String
    let value: CGFloat

    var body: some View {
        HStack {
            Text(name)
                .font(.subheadline)
                .frame(width: 50, alignment: .leading)

            Text("\(Int(value))pt")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 40)

            Rectangle()
                .fill(Color.blue)
                .frame(width: value, height: 16)

            Spacer()
        }
    }
}

struct RadiusPreview: View {
    let name: String
    let radius: CGFloat

    var body: some View {
        VStack(spacing: 4) {
            RoundedRectangle(cornerRadius: radius)
                .fill(Color.blue.opacity(0.3))
                .frame(width: 50, height: 50)

            Text(name)
                .font(.caption2)
                .foregroundStyle(.secondary)

            Text("\(Int(radius))pt")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }
}

struct AnimationCurveRow: View {
    let name: String
    let description: String

    var body: some View {
        HStack {
            Text(name)
                .font(.subheadline)
                .fontWeight(.medium)
                .monospaced()
                .frame(width: 90, alignment: .leading)

            Text(description)
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Flow Layout
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(in: proposal.width ?? 0, subviews: subviews, spacing: spacing)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(in: bounds.width, subviews: subviews, spacing: spacing)
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.positions[index].x,
                                       y: bounds.minY + result.positions[index].y),
                          proposal: .unspecified)
        }
    }

    struct FlowResult {
        var size: CGSize = .zero
        var positions: [CGPoint] = []

        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var x: CGFloat = 0
            var y: CGFloat = 0
            var rowHeight: CGFloat = 0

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

                self.size.width = max(self.size.width, x)
            }

            self.size.height = y + rowHeight
        }
    }
}

// MARK: - Shimmer Effect
struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geometry in
                    LinearGradient(
                        colors: [
                            .clear,
                            .white.opacity(0.5),
                            .clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geometry.size.width * 2)
                    .offset(x: -geometry.size.width + phase * geometry.size.width * 2)
                }
                .mask(content)
            )
            .onAppear {
                withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

extension View {
    func shimmering() -> some View {
        modifier(ShimmerModifier())
    }
}

// MARK: - Dark Mode Toggle Button
struct DarkModeToggleButton: View {
    @Binding var isDarkMode: Bool
    @State private var isAnimating = false

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                isDarkMode.toggle()
                isAnimating = true
            }

            // Reset animation state
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                isAnimating = false
            }
        } label: {
            ZStack {
                // Background pill
                Capsule()
                    .fill(isDarkMode ? Color.indigo.opacity(0.3) : Color.orange.opacity(0.35))
                    .frame(width: 70, height: 36)

                // Sliding circle with icon
                HStack {
                    if isDarkMode {
                        Spacer()
                    }

                    ZStack {
                        Circle()
                            .fill(isDarkMode ? Color.indigo : Color.orange)
                            .frame(width: 28, height: 28)
                            .shadow(color: isDarkMode ? .indigo.opacity(0.5) : .orange.opacity(0.5), radius: 4, x: 0, y: 2)

                        Image(systemName: isDarkMode ? "moon.fill" : "sun.max.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .rotationEffect(.degrees(isAnimating ? 360 : 0))
                    }

                    if !isDarkMode {
                        Spacer()
                    }
                }
                .padding(.horizontal, 4)
                .frame(width: 70)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isDarkMode ? "Switch to light mode" : "Switch to dark mode")
    }
}

// MARK: - Preview
#Preview {
    NavigationStack {
        DesignSystemView()
    }
}
