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

    private var displayAveragePerDay: Double {
        useDummyData ? 145.00 : viewModel.averagePerDay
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

    private var selectedNetWorthEntry: DashboardViewModel.NetWorthEntry? {
        let currency = selectedNetWorthCurrency ?? displayNetWorthCurrencies.first
        return displayNetWorthEntries.first { $0.currency == currency }
    }

    private var selectedNetWorthTrend: DashboardViewModel.NetWorthTrend? {
        let currency = selectedNetWorthCurrency ?? displayNetWorthCurrencies.first
        return displayNetWorthTrends.first { $0.currency == currency }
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

    private var incomeVsExpenseSeries: [MonthlyComparisonPoint] {
        if useDummyData {
            return dummyIncomeVsExpenseSeries
        }
        let months = recentMonthStarts(count: 6)
        let incomeTotals = monthlyTotals(viewModel.incomes.map { ($0.date, $0.amount) })
        let expenseTotals = monthlyTotals(viewModel.expenses.map { ($0.date, $0.amount) })
        return months.enumerated().map { index, date in
            MonthlyComparisonPoint(
                id: index,
                date: date,
                income: incomeTotals[monthKey(date)] ?? 0,
                expense: expenseTotals[monthKey(date)] ?? 0
            )
        }
    }

    private var expenseTimelineSeries: [ExpenseTimelinePoint] {
        if useDummyData {
            return dummyExpenseTimelineSeries
        }
        let months = recentMonthStarts(count: 6)
        let expenseTotals = monthlyTotals(viewModel.expenses.map { ($0.date, $0.amount) })
        return months.enumerated().map { index, date in
            ExpenseTimelinePoint(
                id: index,
                date: date,
                expense: expenseTotals[monthKey(date)] ?? 0
            )
        }
    }

    private var budgetVsSpendSeries: [BudgetSpendPoint] {
        if useDummyData {
            return dummyBudgetVsSpendSeries
        }
        let months = recentMonthStarts(count: 6)
        let expenseTotals = monthlyTotals(viewModel.expenses.map { ($0.date, $0.amount) })
        let budgetTotals = monthlyBudgetTotals(viewModel.budgets)
        return months.enumerated().map { index, date in
            let key = monthKey(date)
            return BudgetSpendPoint(
                id: index,
                date: date,
                budget: budgetTotals[key] ?? displayBudgetAmount,
                spent: expenseTotals[key] ?? 0
            )
        }
    }

    private var smartInsights: [SmartInsight] {
        if useDummyData {
            return dummySmartInsights
        }

        var insights: [SmartInsight] = []
        let daysInMonth = Calendar.current.range(of: .day, in: .month, for: Date())?.count ?? 30
        let projectedSpend = displayAveragePerDay * Double(daysInMonth)
        let budgetDelta = displayBudgetAmount - projectedSpend

        let paceSeverity: InsightSeverity = budgetDelta >= 0 ? .positive : .warning
        insights.append(
            SmartInsight(
                id: "pace",
                title: "Spending pace",
                detail: budgetDelta >= 0
                    ? "On track to stay under budget."
                    : "Projected to exceed budget at this pace.",
                metric: "Projected \(formatCurrency(projectedSpend, currency: displayCurrency))",
                severity: paceSeverity
            )
        )

        if let topCategory = displayExpensesByCategory.first {
            let percentage = displayTotalSpent > 0 ? (topCategory.1 / displayTotalSpent) * 100 : 0
            insights.append(
                SmartInsight(
                    id: "category",
                    title: "Top category",
                    detail: "\(topCategory.0) leads your spend mix.",
                    metric: "\(String(format: "%.0f", percentage))% of monthly spend",
                    severity: .neutral
                )
            )
        }

        let net = displayTotalIncome - displayTotalSpent
        insights.append(
            SmartInsight(
                id: "coverage",
                title: "Income coverage",
                detail: net >= 0 ? "Income covers expenses this month." : "Expenses are above income.",
                metric: "\(net >= 0 ? "Surplus" : "Deficit") \(formatCurrency(abs(net), currency: displayCurrency))",
                severity: net >= 0 ? .positive : .warning
            )
        )

        insights.append(
            SmartInsight(
                id: "transactions",
                title: "Transaction volume",
                detail: "Activity logged this month.",
                metric: "\(displayTransactionCount) transactions",
                severity: .neutral
            )
        )

        return insights
    }

    private var panelVariant: DesignTokensV6.Colors.PanelVariant {
        isDarkMode ? .graphite : .cobalt
    }

    private var accentCyan: Color { DesignTokensV6.Accent.primary(isDarkMode) }
    private var accentPositive: Color { Color(hex: "34D399") ?? .green }
    private var accentNegative: Color { Color(hex: "F87171") ?? .red }
    private var accentRose: Color { Color(hex: "EC4899") ?? .pink }
    private var accentAmber: Color { Color(hex: "FBBF24") ?? .yellow }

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

    private var dummyIncomeVsExpenseSeries: [MonthlyComparisonPoint] {
        let months = recentMonthStarts(count: 6)
        let incomeValues: [Double] = [4_200, 4_600, 4_800, 5_000, 5_200, 5_400]
        let expenseValues: [Double] = [2_800, 3_100, 2_950, 3_300, 3_500, 3_820]
        return months.enumerated().map { index, date in
            MonthlyComparisonPoint(
                id: index,
                date: date,
                income: incomeValues.indices.contains(index) ? incomeValues[index] : 0,
                expense: expenseValues.indices.contains(index) ? expenseValues[index] : 0
            )
        }
    }

    private var dummyExpenseTimelineSeries: [ExpenseTimelinePoint] {
        let months = recentMonthStarts(count: 6)
        let values: [Double] = [2_800, 3_100, 2_950, 3_300, 3_500, 3_820]
        return months.enumerated().map { index, date in
            ExpenseTimelinePoint(
                id: index,
                date: date,
                expense: values.indices.contains(index) ? values[index] : 0
            )
        }
    }

    private var dummyBudgetVsSpendSeries: [BudgetSpendPoint] {
        let months = recentMonthStarts(count: 6)
        let budgetValues: [Double] = [3_600, 3_700, 3_800, 4_000, 4_100, 4_200]
        let spendValues: [Double] = [2_800, 3_100, 2_950, 3_300, 3_500, 3_820]
        return months.enumerated().map { index, date in
            BudgetSpendPoint(
                id: index,
                date: date,
                budget: budgetValues.indices.contains(index) ? budgetValues[index] : displayBudgetAmount,
                spent: spendValues.indices.contains(index) ? spendValues[index] : 0
            )
        }
    }

    private var dummySmartInsights: [SmartInsight] {
        [
            SmartInsight(
                id: "pace",
                title: "Spending pace",
                detail: "On track to stay under budget.",
                metric: "Projected \(formatCurrency(3_820, currency: displayCurrency))",
                severity: .positive
            ),
            SmartInsight(
                id: "category",
                title: "Top category",
                detail: "Groceries leads your spend mix.",
                metric: "28% of monthly spend",
                severity: .neutral
            ),
            SmartInsight(
                id: "coverage",
                title: "Income coverage",
                detail: "Income covers expenses this month.",
                metric: "Surplus \(formatCurrency(1_380, currency: displayCurrency))",
                severity: .positive
            ),
            SmartInsight(
                id: "transactions",
                title: "Transaction volume",
                detail: "Activity logged this month.",
                metric: "23 transactions",
                severity: .neutral
            )
        ]
    }

    private struct MonthlyComparisonPoint: Identifiable {
        let id: Int
        let date: Date
        let income: Double
        let expense: Double
    }

    private struct ExpenseTimelinePoint: Identifiable {
        let id: Int
        let date: Date
        let expense: Double
    }

    private struct BudgetSpendPoint: Identifiable {
        let id: Int
        let date: Date
        let budget: Double
        let spent: Double
    }

    private struct SmartInsight: Identifiable {
        let id: String
        let title: String
        let detail: String
        let metric: String?
        let severity: InsightSeverity
    }

    private enum InsightSeverity {
        case positive
        case warning
        case neutral

        func color(_ isDarkMode: Bool) -> Color {
            switch self {
            case .positive: return DesignTokensV6.Status.positive
            case .warning: return DesignTokensV6.Status.warning
            case .neutral: return DesignTokensV6.Colors.muted(isDarkMode)
            }
        }

        var label: String {
            switch self {
            case .positive: return "Positive"
            case .warning: return "Warning"
            case .neutral: return "Neutral"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                V6Background(isDarkMode: isDarkMode)

                if viewModel.isLoading && viewModel.expenses.isEmpty && !useDummyData {
                    ProgressView("Loading...")
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                } else {
                    // Show dashboard with real data or dummy data as fallback
                    ScrollView {
                        VStack(spacing: 16) {
                            // Row 1: Dual Currency Snapshot
                            netWorthTile
                            smartInsightsTile
                            incomeVsExpensesTile
                            expensesTimelineTile
                            balanceTile
                            budgetVsSpendTile
                            recentTransactionsTile
                        }
                        .padding()
                    }
                    .refreshable {
                        await viewModel.refresh()
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(isDarkMode ? .dark : .light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack {
                        Text("Dashboard")
                            .font(DesignTokensV6.Typography.h2)
                            .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                        Spacer()
                    }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        showingAddExpense = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(DesignTokensV6.Typography.title2)
                            .foregroundStyle(accentCyan)
                    }

                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(DesignTokensV6.Typography.title3)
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
                .font(DesignTokensV6.Typography.custom(size: 48, weight: .regular))
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

            Text("Unable to load data")
                        .font(DesignTokensV6.Typography.h2)
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                    Text(message)
                        .font(DesignTokensV6.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        .multilineTextAlignment(.center)

                    Button {
                        Task { await viewModel.refresh() }
                    } label: {
                        Text("Try Again")
                            .font(DesignTokensV6.Typography.label)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(accentCyan, in: Capsule())
                    }
                }
                .padding()
            }

    // MARK: - Expenses Tile
    private var balanceTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: panelVariant) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("EXPENSES")
                        .font(DesignTokensV6.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                    Text("This month")
                        .font(DesignTokensV6.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                }

                Spacer()

                // Month indicator
                Text(Date().formatted(.dateTime.month(.wide)))
                    .font(DesignTokensV6.Typography.label)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
            }

            // Main Amount
            VStack(spacing: 6) {
                Text(formatCurrency(displayTotalSpent, currency: displayCurrency))
                    .font(DesignTokensV6.Typography.displayLarge)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                // Change indicator
                HStack(spacing: 6) {
                    Image(systemName: displayMonthChange >= 0 ? "arrow.up.right" : "arrow.down.right")
                        .font(DesignTokensV6.Typography.custom(size: 12, weight: .light))

                    Text(String(format: "%.1f%% vs last month", abs(displayMonthChange)))
                        .font(DesignTokensV6.Typography.bodySmall)
                }
                .foregroundStyle(displayMonthChange >= 0 ? DesignTokensV6.Status.negative : DesignTokensV6.Status.positive)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    (displayMonthChange >= 0 ? DesignTokensV6.Status.negative : DesignTokensV6.Status.positive).opacity(0.2),
                    in: Capsule()
                )
            }
            .frame(maxWidth: .infinity)

            // Expense count
            Text("\(displayTransactionCount) transactions this month")
                .font(DesignTokensV6.Typography.label)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Dual Currency Net Worth Tile
    private var netWorthTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .graphite) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("OVERALL NET WORTH")
                        .font(DesignTokensV6.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                    Text("Multi-currency snapshot")
                        .font(DesignTokensV6.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                }

                Spacer()

                if displayNetWorthCurrencies.count > 1 {
                    currencySwitcher(options: displayNetWorthCurrencies)
                }
            }

            VStack(spacing: 12) {
                if let entry = selectedNetWorthEntry {
                    let trend = selectedNetWorthTrend
                    let delta = trend?.change ?? 0
                    let deltaPct = trend?.changePct ?? 0
                    let deltaIsPositive = delta >= 0
                    let deltaColor = deltaIsPositive ? accentPositive : accentNegative

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(entry.currency.rawValue)
                                .font(DesignTokensV6.Typography.micro)
                                .tracking(2)
                                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                            Spacer()

                            Text("\(deltaIsPositive ? "+" : "")\(String(format: "%.1f", deltaPct))% · MoM")
                                .font(DesignTokensV6.Typography.label)
                                .foregroundStyle(deltaColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(deltaColor.opacity(0.18), in: Capsule())
                        }

                        Text(formatCurrency(entry.net, currency: entry.currency))
                            .font(DesignTokensV6.Typography.h2)
                            .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                        Text("Cash \(formatCurrency(entry.cash, currency: entry.currency)) · Liabilities \(formatCurrency(entry.due, currency: entry.currency))")
                            .font(DesignTokensV6.Typography.label)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                        if let trend {
                            Chart(trendPoints(trend)) { point in
                                AreaMark(
                                    x: .value("Month", point.date),
                                    y: .value("Net", point.value)
                                )
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [accentCyan.opacity(0.4), .clear],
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
                                .foregroundStyle(accentCyan)
                            }
                            .frame(height: 70)
                            .chartXAxis(.hidden)
                            .chartYAxis(.hidden)
                        }
                    }
                    .padding(12)
                    .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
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

    // MARK: - Smart Insights Tile
    private var smartInsightsTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .midnight) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SMART INSIGHTS")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                        Text("Highlights from your spending history")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()
                }

                VStack(spacing: 12) {
                    ForEach(smartInsights.prefix(4)) { insight in
                        insightCard(insight)
                    }
                }
            }
        }
    }

    private func insightCard(_ insight: SmartInsight) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(insight.title)
                        .font(DesignTokensV6.Typography.body)
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                    Text(insight.detail)
                        .font(DesignTokensV6.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                }

                Spacer()

                Text(insight.severity.label)
                    .font(DesignTokensV6.Typography.micro)
                    .tracking(2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(insight.severity.color(isDarkMode).opacity(0.2), in: Capsule())
                    .foregroundStyle(insight.severity.color(isDarkMode))
            }

            if let metric = insight.metric {
                Text("Key metric: \(metric)")
                    .font(DesignTokensV6.Typography.label)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
            }
        }
        .padding(12)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
    }

    // MARK: - Income vs Expenses Tile
    private var incomeVsExpensesTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .graphite) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("INCOME VS EXPENSES")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        Text("Monthly comparison")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()
                }

                Chart(incomeVsExpenseSeries) { point in
                    BarMark(
                        x: .value("Month", point.date, unit: .month),
                        y: .value("Amount", point.income)
                    )
                    .foregroundStyle(accentCyan)
                    .position(by: .value("Type", "Income"))

                    BarMark(
                        x: .value("Month", point.date, unit: .month),
                        y: .value("Amount", point.expense)
                    )
                    .foregroundStyle(accentRose)
                    .position(by: .value("Type", "Expenses"))
                }
                .frame(height: 220)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .month)) { value in
                        AxisValueLabel {
                            if let date = value.as(Date.self) {
                                Text(date.formatted(.dateTime.month(.abbreviated)))
                            }
                        }
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine()
                            .foregroundStyle(DesignTokensV6.Colors.glassBorder(isDarkMode))
                        AxisValueLabel()
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }
                }
            }
        }
    }

    // MARK: - Expense Timeline Tile
    private var expensesTimelineTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .cobalt) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("EXPENSE TIMELINE")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        Text("Totals per month")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()
                }

                Chart(expenseTimelineSeries) { point in
                    AreaMark(
                        x: .value("Month", point.date, unit: .month),
                        y: .value("Spend", point.expense)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [accentCyan.opacity(0.35), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Month", point.date, unit: .month),
                        y: .value("Spend", point.expense)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                    .foregroundStyle(accentCyan)
                }
                .frame(height: 200)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .month)) { value in
                        AxisValueLabel {
                            if let date = value.as(Date.self) {
                                Text(date.formatted(.dateTime.month(.abbreviated)))
                            }
                        }
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine()
                            .foregroundStyle(DesignTokensV6.Colors.glassBorder(isDarkMode))
                        AxisValueLabel()
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }
                }
            }
        }
    }

    // MARK: - Budget vs Spend Tile
    private var budgetVsSpendTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .graphite) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("BUDGET VS SPEND")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        Text("Last 6 months")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()
                }

                Chart(budgetVsSpendSeries) { point in
                    BarMark(
                        x: .value("Month", point.date, unit: .month),
                        y: .value("Budget", point.budget)
                    )
                    .foregroundStyle(DesignTokensV6.Accent.secondary(isDarkMode))
                    .position(by: .value("Type", "Budget"))

                    BarMark(
                        x: .value("Month", point.date, unit: .month),
                        y: .value("Spend", point.spent)
                    )
                    .foregroundStyle(accentRose)
                    .position(by: .value("Type", "Spend"))
                }
                .frame(height: 200)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .month)) { value in
                        AxisValueLabel {
                            if let date = value.as(Date.self) {
                                Text(date.formatted(.dateTime.month(.abbreviated)))
                            }
                        }
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine()
                            .foregroundStyle(DesignTokensV6.Colors.glassBorder(isDarkMode))
                        AxisValueLabel()
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }
                }
            }
        }
    }

    // MARK: - Recent Transactions Tile (V5)
    private var recentTransactionsTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: panelVariant) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("RECENT TRANSACTIONS")
                        .font(DesignTokensV6.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                    Text("Latest activity")
                        .font(DesignTokensV6.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                }

                Spacer()

                NavigationLink {
                    ExpensesListView()
                } label: {
                    Text("See All")
                        .font(DesignTokensV6.Typography.label)
                        .foregroundStyle(accentCyan)
                }
            }

            if viewModel.recentExpenses.isEmpty {
                // Empty state
                VStack(spacing: 12) {
                    Image(systemName: "tray")
                        .font(DesignTokensV6.Typography.custom(size: 32, weight: .regular))
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                    Text("No expenses yet")
                        .font(DesignTokensV6.Typography.body)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                    Button {
                        showingAddExpense = true
                    } label: {
                        Text("Add Expense")
                            .font(DesignTokensV6.Typography.label)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(
                                LinearGradient(
                                    colors: [accentCyan, DesignTokensV6.Accent.secondary(isDarkMode)],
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
                                .background(DesignTokensV6.Colors.glassBorder(isDarkMode))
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

    private func monthKey(_ date: Date) -> String {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        return "\(year)-\(month)"
    }

    private func monthlyTotals(_ items: [(Date, Double)]) -> [String: Double] {
        var totals: [String: Double] = [:]
        for (date, amount) in items {
            totals[monthKey(date), default: 0] += amount
        }
        return totals
    }

    private func monthlyBudgetTotals(_ budgets: [APIBudget]) -> [String: Double] {
        var totals: [String: Double] = [:]
        for budget in budgets {
            let key = "\(budget.year)-\(budget.month)"
            totals[key, default: 0] += budget.amount
        }
        return totals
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
                        .font(DesignTokensV6.Typography.label)
                        .textCase(.uppercase)
                        .tracking(2)
                        .foregroundStyle(isSelected ? accentPositive : DesignTokensV6.Colors.muted(isDarkMode))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            isSelected ? accentPositive.opacity(0.2) : Color.clear,
                            in: Capsule()
                        )
                        .overlay(
                            Capsule()
                                .stroke(isSelected ? accentPositive.opacity(0.7) : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
        .overlay(
            Capsule()
                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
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
                        .font(DesignTokensV6.Typography.custom(size: 16, weight: .light))
                        .foregroundStyle(.cyan)
                }

            // Description & date
            VStack(alignment: .leading, spacing: 4) {
                Text(expense.description)
                    .font(DesignTokensV6.Typography.body)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                    .lineLimit(1)

                Text(expense.date.formatted(.dateTime.month(.abbreviated).day()))
                    .font(DesignTokensV6.Typography.label)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
            }

            Spacer()

            // Amount
            Text(formatAmount(expense.amount, currency: expense.currency))
                .font(DesignTokensV6.Typography.body)
                .foregroundStyle(DesignTokensV6.Status.negative)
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
