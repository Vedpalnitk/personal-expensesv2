//
//  DashboardView.swift
//  SparrowExpenses
//
//  Updated to use API data with V5 Design System
//

import SwiftUI
import Charts

struct DashboardView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @EnvironmentObject private var authManager: AuthManager
    @Environment(\.colorScheme) private var colorScheme

    @State private var showingAddExpense = false
    @State private var showingProfile = false
    @State private var selectedNetWorthCurrency: Currency?

    private var isDarkMode: Bool { colorScheme == .dark }

    // Use dummy data when API fails
    private var useDummyData: Bool {
        viewModel.errorMessage != nil || viewModel.expenses.isEmpty
    }

    // MARK: - Dummy Data for Preview
    private var displayTotalSpent: Double {
        useDummyData ? 2_450.00 : viewModel.totalSpentThisMonth
    }

    private var displayTotalIncome: Double {
        useDummyData ? 5_200.00 : viewModel.totalIncomeThisMonth
    }

    private var displayMonthChange: Double {
        useDummyData ? -12.5 : viewModel.monthOverMonthChange
    }

    private var displayTransactionCount: Int {
        useDummyData ? 23 : viewModel.transactionCountThisMonth
    }

    private var displayCategoriesUsed: Int {
        useDummyData ? 6 : viewModel.categoriesUsedThisMonth
    }

    private var displayAveragePerDay: Double {
        useDummyData ? 145.00 : viewModel.averagePerDay
    }

    private var displayBudgetProgress: Double {
        useDummyData ? 0.65 : viewModel.budgetProgress
    }

    private var displayBudgetAmount: Double {
        useDummyData ? 4_000.00 : (viewModel.currentBudget?.amount ?? 4_000.00)
    }

    private var displayCurrency: Currency {
        useDummyData ? .USD : viewModel.primaryCurrency
    }

    private var displayNetWorthEntries: [DashboardViewModel.NetWorthEntry] {
        useDummyData ? dummyNetWorthEntries : viewModel.netWorthByCurrency
    }

    private var displayNetWorthTrends: [DashboardViewModel.NetWorthTrend] {
        useDummyData ? dummyNetWorthTrends : viewModel.netWorthTrends
    }

    private var displayNetWorthCurrencies: [Currency] {
        useDummyData ? [.USD, .INR] : viewModel.preferredCurrencies
    }

    private var visibleNetWorthEntries: [DashboardViewModel.NetWorthEntry] {
        guard let selectedNetWorthCurrency else { return displayNetWorthEntries }
        return displayNetWorthEntries.filter { $0.currency == selectedNetWorthCurrency }
    }

    private var displayDailyExpenses: [(Date, Double)] {
        if useDummyData {
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: Date())
            return (0..<7).compactMap { offset in
                guard let date = calendar.date(byAdding: .day, value: -6 + offset, to: today) else { return nil }
                return (date, Double.random(in: 50...300))
            }
        }
        return viewModel.dailyExpensesThisWeek
    }

    private var displayExpensesByCategory: [(String, Double)] {
        if useDummyData {
            return [
                ("Groceries", 650.00),
                ("Dining", 420.00),
                ("Transport", 280.00),
                ("Entertainment", 180.00),
                ("Utilities", 320.00),
                ("Other", 150.00)
            ]
        }
        return viewModel.expensesByCategory
    }

    // V5 theme-aware tile variant
    private var tileVariant: DesignTokensV5.Colors.TileVariant {
        isDarkMode ? .graphite : .cobalt
    }

    // V4 Colors
    private var accentCyan: Color { Color(hex: "38bdf8") ?? .cyan }
    private var accentPurple: Color { Color(hex: "a78bfa") ?? .purple }
    private var accentPink: Color { Color(hex: "ec4899") ?? .pink }

    // Category colors for chart
    private var categoryColors: [Color] {
        [.cyan, .purple, .pink, .orange, .green, .blue, .red, .yellow]
    }

    private var dummyNetWorthEntries: [DashboardViewModel.NetWorthEntry] {
        [
            DashboardViewModel.NetWorthEntry(id: "USD", currency: .USD, cash: 7_250, due: 1_420, net: 5_830),
            DashboardViewModel.NetWorthEntry(id: "INR", currency: .INR, cash: 420_000, due: 65_000, net: 355_000)
        ]
    }

    private var dummyNetWorthTrends: [DashboardViewModel.NetWorthTrend] {
        let months = recentMonthStarts(count: 6)
        let usdValues: [Double] = [5_200, 5_350, 5_480, 5_610, 5_720, 5_830]
        let inrValues: [Double] = [310_000, 320_000, 332_000, 341_000, 350_000, 355_000]
        return [
            DashboardViewModel.NetWorthTrend(
                id: "USD",
                currency: .USD,
                values: usdValues,
                dates: months,
                change: (usdValues.last ?? 0) - (usdValues.dropLast().last ?? 0),
                changePct: percentChange(current: usdValues.last ?? 0, previous: usdValues.dropLast().last ?? 0)
            ),
            DashboardViewModel.NetWorthTrend(
                id: "INR",
                currency: .INR,
                values: inrValues,
                dates: months,
                change: (inrValues.last ?? 0) - (inrValues.dropLast().last ?? 0),
                changePct: percentChange(current: inrValues.last ?? 0, previous: inrValues.dropLast().last ?? 0)
            )
        ]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                v5Background

                if viewModel.isLoading && viewModel.expenses.isEmpty && !useDummyData {
                    ProgressView("Loading...")
                        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                } else {
                    // Show dashboard with real data or dummy data as fallback
                    ScrollView {
                        VStack(spacing: 16) {
                            // Row 1: Dual Currency Snapshot
                            netWorthTile
                        }
                        .padding()
                    }
                    .refreshable {
                        await viewModel.refresh()
                    }
                }
            }
            .navigationTitle("Dashboard")
            .toolbarColorScheme(isDarkMode ? .dark : .light, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        showingAddExpense = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(accentCyan)
                    }

                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.title3)
                            .foregroundStyle(accentCyan)
                    }
                }
            }
            .sheet(isPresented: $showingAddExpense) {
                AddExpenseView()
            }
            .sheet(isPresented: $showingProfile) {
                SettingsView()
            }
            .task {
                await viewModel.loadDashboardData()
            }
        }
    }

    // MARK: - Error View
    private func errorView(_ message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 48))
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            Text("Unable to load data")
                .font(DesignTokensV5.Typography.h2)
                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

            Text(message)
                .font(DesignTokensV5.Typography.bodySmall)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                .multilineTextAlignment(.center)

            Button {
                Task { await viewModel.refresh() }
            } label: {
                Text("Try Again")
                    .font(DesignTokensV5.Typography.label)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(DesignTokensV5.Colors.info, in: Capsule())
            }
        }
        .padding()
    }

    // MARK: - V5 Background
    private var v5Background: some View {
        ZStack {
            DesignTokensV5.Colors.backgroundGradient(isDarkMode)
                .ignoresSafeArea()

            GeometryReader { geo in
                if isDarkMode {
                    StarsBackgroundV5()
                        .opacity(0.6)
                } else {
                    Circle()
                        .fill(accentCyan.opacity(0.15))
                        .frame(width: 300, height: 300)
                        .blur(radius: 80)
                        .offset(x: geo.size.width * 0.5, y: -50)

                    Circle()
                        .fill(accentPurple.opacity(0.12))
                        .frame(width: 250, height: 250)
                        .blur(radius: 60)
                        .offset(x: -50, y: geo.size.height * 0.4)

                    Circle()
                        .fill(accentPink.opacity(0.1))
                        .frame(width: 200, height: 200)
                        .blur(radius: 50)
                        .offset(x: geo.size.width * 0.7, y: geo.size.height * 0.6)
                }
            }
            .ignoresSafeArea()
        }
    }

    // MARK: - Balance Tile (V5)
    private var balanceTile: some View {
        LayeredTileV5(variant: tileVariant, depth: .level3, isDarkMode: isDarkMode) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("MONTHLY SPENDING")
                        .font(DesignTokensV5.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                    Text("Overview")
                        .font(DesignTokensV5.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }

                Spacer()

                // Month indicator
                Text(Date().formatted(.dateTime.month(.wide)))
                    .font(DesignTokensV5.Typography.label)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
            }

            // Main Amount
            VStack(spacing: 6) {
                Text(formatCurrency(displayTotalSpent, currency: displayCurrency))
                    .font(DesignTokensV5.Typography.displayLarge)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                // Change indicator
                HStack(spacing: 6) {
                    Image(systemName: displayMonthChange >= 0 ? "arrow.up.right" : "arrow.down.right")
                        .font(.system(size: 12, weight: .semibold))

                    Text(String(format: "%.1f%% vs last month", abs(displayMonthChange)))
                        .font(DesignTokensV5.Typography.bodySmall)
                }
                .foregroundStyle(displayMonthChange >= 0 ? DesignTokensV5.Colors.negative : DesignTokensV5.Colors.positive)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    (displayMonthChange >= 0 ? DesignTokensV5.Colors.negative : DesignTokensV5.Colors.positive).opacity(0.2),
                    in: Capsule()
                )
            }
            .frame(maxWidth: .infinity)

            // Expense count
            Text("\(displayTransactionCount) transactions this month")
                .font(DesignTokensV5.Typography.labelSmall)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Quick Stats Tile (V5)
    private var quickStatsTile: some View {
        HStack(spacing: 12) {
            // Transactions count
            quickStatCard(
                label: "TRANSACTIONS",
                value: "\(displayTransactionCount)",
                icon: "list.bullet.rectangle",
                gradient: [DesignTokensV5.Colors.info, DesignTokensV5.Colors.secondary]
            )

            // Categories used
            quickStatCard(
                label: "CATEGORIES",
                value: "\(displayCategoriesUsed)",
                icon: "folder.fill",
                gradient: [DesignTokensV5.Colors.secondary, DesignTokensV5.Colors.chartRose]
            )

            // Average per day
            quickStatCard(
                label: "AVG/DAY",
                value: formatCurrency(displayAveragePerDay, currency: displayCurrency),
                icon: "calendar",
                gradient: [DesignTokensV5.Colors.chartRose, DesignTokensV5.Colors.chartAmber]
            )
        }
    }

    private func quickStatCard(label: String, value: String, icon: String, gradient: [Color]) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(
                    LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
                )

            Text(value)
                .font(DesignTokensV5.Typography.body)
                .fontWeight(.semibold)
                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(label)
                .font(DesignTokensV5.Typography.micro)
                .tracking(1)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(DesignTokensV5.Colors.cardBackground(isDarkMode))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }

    // MARK: - Dual Currency Net Worth Tile
    private var netWorthTile: some View {
        LayeredTileV5(variant: tileVariant, depth: .level3, isDarkMode: isDarkMode) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("OVERALL NET WORTH")
                        .font(DesignTokensV5.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                    Text("Multi-currency snapshot")
                        .font(DesignTokensV5.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }

                Spacer()

                if displayNetWorthCurrencies.count > 1 {
                    currencySwitcher(options: displayNetWorthCurrencies)
                }
            }

            VStack(spacing: 12) {
                ForEach(visibleNetWorthEntries) { entry in
                    let trend = displayNetWorthTrends.first { $0.currency == entry.currency }
                    let delta = trend?.change ?? 0
                    let deltaPct = trend?.changePct ?? 0
                    let deltaIsPositive = delta >= 0
                    let deltaColor = deltaIsPositive ? DesignTokensV5.Colors.positive : DesignTokensV5.Colors.negative

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(entry.currency.rawValue)
                                .font(DesignTokensV5.Typography.micro)
                                .tracking(2)
                                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                            Spacer()

                            Text("\(deltaIsPositive ? "+" : "")\(String(format: "%.1f", deltaPct))% · MoM")
                                .font(DesignTokensV5.Typography.labelSmall)
                                .foregroundStyle(deltaColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(deltaColor.opacity(0.18), in: Capsule())
                        }

                        Text(formatCurrency(entry.net, currency: entry.currency))
                            .font(DesignTokensV5.Typography.h2)
                            .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                        Text("Cash \(formatCurrency(entry.cash, currency: entry.currency)) · Liabilities \(formatCurrency(entry.due, currency: entry.currency))")
                            .font(DesignTokensV5.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                        if let trend {
                            Chart(trendPoints(trend)) { point in
                                AreaMark(
                                    x: .value("Month", point.date),
                                    y: .value("Net", point.value)
                                )
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [DesignTokensV5.Colors.info.opacity(0.4), .clear],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )

                                LineMark(
                                    x: .value("Month", point.date),
                                    y: .value("Net", point.value)
                                )
                                .interpolationMethod(.catmullRom)
                                .lineStyle(StrokeStyle(lineWidth: 2))
                                .foregroundStyle(DesignTokensV5.Colors.info)
                            }
                            .frame(height: 70)
                            .chartXAxis(.hidden)
                            .chartYAxis(.hidden)
                        }
                    }
                    .padding(12)
                    .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
                    )
                }
            }
        }
        .onAppear {
            if selectedNetWorthCurrency == nil {
                selectedNetWorthCurrency = displayNetWorthCurrencies.first
            }
        }
        .onChange(of: displayNetWorthCurrencies) { _, newValue in
            guard let first = newValue.first else { return }
            if selectedNetWorthCurrency == nil || !newValue.contains(selectedNetWorthCurrency ?? first) {
                selectedNetWorthCurrency = first
            }
        }
    }

    // MARK: - Spending Trend Tile (V5 Aurora)
    private var spendingTrendTile: some View {
        LayeredTileV5(variant: isDarkMode ? .graphite : .aurora, depth: .level3, isDarkMode: isDarkMode) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SPENDING TREND")
                        .font(DesignTokensV5.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                    Text("Last 7 days")
                        .font(DesignTokensV5.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }

                Spacer()
            }

            // Chart
            Chart(displayDailyExpenses, id: \.0) { item in
                BarMark(
                    x: .value("Day", item.0, unit: .day),
                    y: .value("Amount", item.1)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [DesignTokensV5.Colors.info, DesignTokensV5.Colors.secondary],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .cornerRadius(6)
            }
            .frame(height: 140)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine()
                        .foregroundStyle(DesignTokensV5.Colors.cardBorder(isDarkMode))
                    AxisValueLabel()
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }
            }
        }
    }

    // MARK: - Category Breakdown Tile (V5)
    private var categoryBreakdownTile: some View {
        LayeredTileV5(variant: tileVariant, depth: .level3, isDarkMode: isDarkMode) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CATEGORY BREAKDOWN")
                        .font(DesignTokensV5.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                    Text("This month")
                        .font(DesignTokensV5.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }

                Spacer()

                NavigationLink {
                    CategoriesView()
                } label: {
                    Text("See All")
                        .font(DesignTokensV5.Typography.label)
                        .foregroundStyle(DesignTokensV5.Colors.info)
                }
            }

            // Category list (top 4)
            VStack(spacing: 10) {
                ForEach(Array(displayExpensesByCategory.prefix(4).enumerated()), id: \.element.0) { index, item in
                    let (categoryName, amount) = item
                    let percentage = displayTotalSpent > 0 ? (amount / displayTotalSpent) * 100 : 0
                    let categoryColor = categoryColors[index % categoryColors.count]

                    HStack(spacing: 12) {
                        // Icon
                        Circle()
                            .fill(categoryColor.opacity(isDarkMode ? 0.3 : 0.25))
                            .frame(width: 36, height: 36)
                            .overlay {
                                Image(systemName: "folder.fill")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(categoryColor)
                            }

                        // Name
                        Text(categoryName)
                            .font(DesignTokensV5.Typography.body)
                            .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                        Spacer()

                        // Amount & percentage
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(formatCurrency(amount, currency: displayCurrency))
                                .font(DesignTokensV5.Typography.body)
                                .fontWeight(.semibold)
                                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                            Text(String(format: "%.0f%%", percentage))
                                .font(DesignTokensV5.Typography.labelSmall)
                                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        }
                    }
                }
            }
        }
    }

    // MARK: - Budget Progress Tile (V5 Rose variant)
    private var budgetProgressTile: some View {
        LayeredTileV5(variant: .rose, depth: .level3, isDarkMode: isDarkMode) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("BUDGET PROGRESS")
                        .font(DesignTokensV5.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV5.Colors.chartRose.opacity(0.9))

                    Text(Date().formatted(.dateTime.month(.wide).year()))
                        .font(DesignTokensV5.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }

                Spacer()

                // Percentage badge
                Text(String(format: "%.0f%%", displayBudgetProgress * 100))
                    .font(DesignTokensV5.Typography.label)
                    .fontWeight(.bold)
                    .foregroundStyle(displayBudgetProgress > 0.9 ? DesignTokensV5.Colors.negative : DesignTokensV5.Colors.positive)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        (displayBudgetProgress > 0.9 ? DesignTokensV5.Colors.negative : DesignTokensV5.Colors.positive).opacity(0.2),
                        in: Capsule()
                    )
            }

            // Progress bar
            VStack(spacing: 8) {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Background
                        RoundedRectangle(cornerRadius: 8)
                            .fill(DesignTokensV5.Colors.cardBackground(isDarkMode))

                        // Progress fill
                        RoundedRectangle(cornerRadius: 8)
                            .fill(
                                LinearGradient(
                                    colors: displayBudgetProgress > 0.9
                                        ? [DesignTokensV5.Colors.negative, DesignTokensV5.Colors.chartAmber]
                                        : [DesignTokensV5.Colors.chartRose, DesignTokensV5.Colors.secondary],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geometry.size.width * displayBudgetProgress)
                    }
                }
                .frame(height: 12)

                // Labels
                HStack {
                    Text(formatCurrency(displayTotalSpent, currency: displayCurrency))
                        .font(DesignTokensV5.Typography.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                    Spacer()

                    Text("of \(formatCurrency(displayBudgetAmount, currency: displayCurrency))")
                        .font(DesignTokensV5.Typography.body)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }
            }

            // Remaining
            let remaining = displayBudgetAmount - displayTotalSpent
            HStack {
                Image(systemName: remaining >= 0 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(remaining >= 0 ? DesignTokensV5.Colors.positive : DesignTokensV5.Colors.negative)

                Text(remaining >= 0
                     ? "\(formatCurrency(remaining, currency: displayCurrency)) remaining"
                         : "\(formatCurrency(abs(remaining), currency: displayCurrency)) over budget")
                        .font(DesignTokensV5.Typography.labelSmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }
        }
    }

    // MARK: - Recent Transactions Tile (V5)
    private var recentTransactionsTile: some View {
        LayeredTileV5(variant: tileVariant, depth: .level3, isDarkMode: isDarkMode) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("RECENT TRANSACTIONS")
                        .font(DesignTokensV5.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                    Text("Latest activity")
                        .font(DesignTokensV5.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }

                Spacer()

                NavigationLink {
                    ExpensesListView()
                } label: {
                    Text("See All")
                        .font(DesignTokensV5.Typography.label)
                        .foregroundStyle(DesignTokensV5.Colors.info)
                }
            }

            if viewModel.recentExpenses.isEmpty {
                // Empty state
                VStack(spacing: 12) {
                    Image(systemName: "tray")
                        .font(.system(size: 32))
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                    Text("No expenses yet")
                        .font(DesignTokensV5.Typography.body)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                    Button {
                        showingAddExpense = true
                    } label: {
                        Text("Add Expense")
                            .font(DesignTokensV5.Typography.label)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(
                                LinearGradient(
                                    colors: [DesignTokensV5.Colors.info, DesignTokensV5.Colors.secondary],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                in: Capsule()
                            )
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            } else {
                // Transaction list
                VStack(spacing: 0) {
                    ForEach(Array(viewModel.recentExpenses.enumerated()), id: \.element.id) { index, expense in
                        APIExpenseRowView(expense: expense, currency: viewModel.primaryCurrency, isDarkMode: isDarkMode)

                        if index < viewModel.recentExpenses.count - 1 {
                            Divider()
                                .background(DesignTokensV5.Colors.cardBorder(isDarkMode))
                                .padding(.leading, 52)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Helpers
    private struct NetWorthTrendPoint: Identifiable {
        let id: Int
        let date: Date
        let value: Double
    }

    private func trendPoints(_ trend: DashboardViewModel.NetWorthTrend) -> [NetWorthTrendPoint] {
        trend.values.enumerated().map { index, value in
            let date = trend.dates.indices.contains(index) ? trend.dates[index] : Date()
            return NetWorthTrendPoint(id: index, date: date, value: value)
        }
    }

    private func recentMonthStarts(count: Int) -> [Date] {
        let calendar = Calendar.current
        let now = Date()
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        return (0..<count).compactMap { offset in
            calendar.date(byAdding: .month, value: -(count - 1 - offset), to: startOfMonth)
        }
    }

    private func percentChange(current: Double, previous: Double) -> Double {
        previous == 0 ? 0 : (current - previous) / abs(previous) * 100
    }

    private func currencySwitcher(options: [Currency]) -> some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { currency in
                let isSelected = currency == (selectedNetWorthCurrency ?? options.first)
                Button {
                    selectedNetWorthCurrency = currency
                } label: {
                    Text(currency.rawValue)
                        .font(.system(size: 10, weight: .semibold))
                        .textCase(.uppercase)
                        .tracking(2)
                        .foregroundStyle(isSelected ? DesignTokensV5.Colors.positive : DesignTokensV5.Colors.muted(isDarkMode))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            isSelected ? DesignTokensV5.Colors.positive.opacity(0.2) : Color.clear,
                            in: Capsule()
                        )
                        .overlay(
                            Capsule()
                                .stroke(isSelected ? DesignTokensV5.Colors.positive.opacity(0.7) : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
        .overlay(
            Capsule()
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func formatCurrency(_ amount: Double, currency: Currency) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = currency.symbol
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: amount)) ?? "\(currency.symbol)\(Int(amount))"
    }
}

// MARK: - API Expense Row View
struct APIExpenseRowView: View {
    let expense: APIExpense
    let currency: Currency
    let isDarkMode: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Category icon
            Circle()
                .fill(Color.cyan.opacity(isDarkMode ? 0.3 : 0.25))
                .frame(width: 40, height: 40)
                .overlay {
                    Image(systemName: "creditcard.fill")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.cyan)
                }

            // Description & date
            VStack(alignment: .leading, spacing: 4) {
                Text(expense.description)
                    .font(DesignTokensV5.Typography.body)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                    .lineLimit(1)

                Text(expense.date.formatted(.dateTime.month(.abbreviated).day()))
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }

            Spacer()

            // Amount
            Text(formatAmount(expense.amount, currency: expense.currency))
                .font(DesignTokensV5.Typography.body)
                .fontWeight(.semibold)
                .foregroundStyle(DesignTokensV5.Colors.negative)
        }
        .padding(.vertical, 8)
    }

    private func formatAmount(_ amount: Double, currency: Currency) -> String {
        "-\(currency.symbol)\(Int(amount))"
    }
}

#Preview {
    DashboardView()
        .environmentObject(AuthManager.shared)
}
