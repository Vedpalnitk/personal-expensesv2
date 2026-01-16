//
//  DashboardView.swift
//  SparrowExpenses
//
//  Updated with V5 Design System - Day/Night Theme

import SwiftUI
import SwiftData
import Charts

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @Query private var categories: [Category]
    @Query private var budgets: [Budget]

    @State private var showingAddExpense = false

    private var isDarkMode: Bool { colorScheme == .dark }

    // V5 theme-aware tile variant
    private var tileVariant: DesignTokensV5.Colors.TileVariant {
        isDarkMode ? .graphite : .cobalt
    }

    // MARK: - Computed Properties
    private var totalSpentThisMonth: Double {
        let now = Date()
        let startOfMonth = now.startOfMonth
        let endOfMonth = now.endOfMonth
        return expenses
            .filter { $0.date >= startOfMonth && $0.date <= endOfMonth }
            .reduce(0) { $0 + $1.amount }
    }

    private var totalSpentLastMonth: Double {
        let now = Date()
        guard let lastMonth = Calendar.current.date(byAdding: .month, value: -1, to: now) else { return 0 }
        let startOfLastMonth = lastMonth.startOfMonth
        let endOfLastMonth = lastMonth.endOfMonth
        return expenses
            .filter { $0.date >= startOfLastMonth && $0.date <= endOfLastMonth }
            .reduce(0) { $0 + $1.amount }
    }

    private var monthOverMonthChange: Double {
        guard totalSpentLastMonth > 0 else { return 0 }
        return ((totalSpentThisMonth - totalSpentLastMonth) / totalSpentLastMonth) * 100
    }

    private var recentExpenses: [Expense] {
        Array(expenses.prefix(5))
    }

    private var expensesByCategory: [(Category, Double)] {
        var result: [(Category, Double)] = []
        let thisMonth = expenses.filter {
            $0.date >= Date().startOfMonth && $0.date <= Date().endOfMonth
        }
        for category in categories {
            let total = thisMonth
                .filter { $0.category?.id == category.id }
                .reduce(0) { $0 + $1.amount }
            if total > 0 {
                result.append((category, total))
            }
        }
        return result.sorted { $0.1 > $1.1 }
    }

    private var dailyExpensesThisWeek: [(Date, Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let weekAgo = calendar.date(byAdding: .day, value: -6, to: today) else { return [] }

        var result: [(Date, Double)] = []
        for dayOffset in 0...6 {
            guard let date = calendar.date(byAdding: .day, value: dayOffset, to: weekAgo) else { continue }
            let dayExpenses = expenses.filter {
                calendar.isDate($0.date, inSameDayAs: date)
            }
            let total = dayExpenses.reduce(0) { $0 + $1.amount }
            result.append((date, total))
        }
        return result
    }

    private var currentBudget: Budget? {
        let (month, year) = Date().monthYear
        return budgets.first { $0.month == month && $0.year == year }
    }

    private var budgetProgress: Double {
        guard let budget = currentBudget, budget.amount > 0 else { return 0 }
        return min(totalSpentThisMonth / budget.amount, 1.0)
    }

    // V4 Colors
    private var accentCyan: Color { Color(hex: "38bdf8") ?? .cyan }
    private var accentPurple: Color { Color(hex: "a78bfa") ?? .purple }
    private var accentPink: Color { Color(hex: "ec4899") ?? .pink }
    private var accentEmerald: Color { Color(hex: "34d399") ?? .green }
    private var accentAmber: Color { Color(hex: "fbbf24") ?? .yellow }
    private var accentRose: Color { Color(hex: "f43f5e") ?? .red }

    var body: some View {
        NavigationStack {
            ZStack {
                v5Background

                ScrollView {
                    VStack(spacing: 16) {
                        // Row 1: Balance Card
                        balanceTile

                        // Row 2: Quick Stats
                        quickStatsTile

                        // Row 3: Spending Trend (7 days)
                        if !dailyExpensesThisWeek.isEmpty {
                            spendingTrendTile
                        }

                        // Row 4: Category Breakdown
                        if !expensesByCategory.isEmpty {
                            categoryBreakdownTile
                        }

                        // Row 5: Budget Progress (if budget exists)
                        if currentBudget != nil {
                            budgetProgressTile
                        }

                        // Row 6: Recent Transactions
                        recentTransactionsTile
                    }
                    .padding()
                }
            }
            .navigationTitle("Dashboard")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddExpense = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(accentCyan)
                    }
                }
            }
            .sheet(isPresented: $showingAddExpense) {
                AddExpenseView()
            }
        }
    }

    // MARK: - V5 Background
    private var v5Background: some View {
        ZStack {
            DesignTokensV5.Colors.backgroundGradient(isDarkMode)
                .ignoresSafeArea()

            GeometryReader { geo in
                if isDarkMode {
                    // Night sky stars for dark mode
                    StarsBackgroundV5()
                        .opacity(0.6)
                } else {
                    // Floating orbs for light mode (blue sky)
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
                Text(totalSpentThisMonth.asCurrency)
                    .font(DesignTokensV5.Typography.displayLarge)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                // Change indicator
                HStack(spacing: 6) {
                    Image(systemName: monthOverMonthChange >= 0 ? "arrow.up.right" : "arrow.down.right")
                        .font(.system(size: 12, weight: .semibold))

                    Text(String(format: "%.1f%% vs last month", abs(monthOverMonthChange)))
                        .font(DesignTokensV5.Typography.bodySmall)
                }
                .foregroundStyle(monthOverMonthChange >= 0 ? DesignTokensV5.Colors.negative : DesignTokensV5.Colors.positive)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    (monthOverMonthChange >= 0 ? DesignTokensV5.Colors.negative : DesignTokensV5.Colors.positive).opacity(0.2),
                    in: Capsule()
                )
            }
            .frame(maxWidth: .infinity)

            // Expense count
            Text("\(expenses.filter { $0.date >= Date().startOfMonth }.count) transactions this month")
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
                value: "\(expenses.filter { $0.date >= Date().startOfMonth }.count)",
                icon: "list.bullet.rectangle",
                gradient: [DesignTokensV5.Colors.info, DesignTokensV5.Colors.secondary]
            )

            // Categories used
            quickStatCard(
                label: "CATEGORIES",
                value: "\(expensesByCategory.count)",
                icon: "folder.fill",
                gradient: [DesignTokensV5.Colors.secondary, DesignTokensV5.Colors.chartRose]
            )

            // Average per day
            let daysInMonth = Calendar.current.component(.day, from: Date())
            let avgPerDay = daysInMonth > 0 ? totalSpentThisMonth / Double(daysInMonth) : 0
            quickStatCard(
                label: "AVG/DAY",
                value: avgPerDay.asCurrency,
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
            Chart(dailyExpensesThisWeek, id: \.0) { item in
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
                ForEach(Array(expensesByCategory.prefix(4).enumerated()), id: \.element.0.id) { _, item in
                    let (category, amount) = item
                    let percentage = totalSpentThisMonth > 0 ? (amount / totalSpentThisMonth) * 100 : 0

                    HStack(spacing: 12) {
                        // Icon
                        Circle()
                            .fill(category.color.opacity(isDarkMode ? 0.3 : 0.25))
                            .frame(width: 36, height: 36)
                            .overlay {
                                Image(systemName: category.icon)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(category.color)
                            }

                        // Name
                        Text(category.name)
                            .font(DesignTokensV5.Typography.body)
                            .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                        Spacer()

                        // Amount & percentage
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(amount.asCurrency)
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
                Text(String(format: "%.0f%%", budgetProgress * 100))
                    .font(DesignTokensV5.Typography.label)
                    .fontWeight(.bold)
                    .foregroundStyle(budgetProgress > 0.9 ? DesignTokensV5.Colors.negative : DesignTokensV5.Colors.positive)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        (budgetProgress > 0.9 ? DesignTokensV5.Colors.negative : DesignTokensV5.Colors.positive).opacity(0.2),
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
                                    colors: budgetProgress > 0.9
                                        ? [DesignTokensV5.Colors.negative, DesignTokensV5.Colors.chartAmber]
                                        : [DesignTokensV5.Colors.chartRose, DesignTokensV5.Colors.secondary],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geometry.size.width * budgetProgress)
                    }
                }
                .frame(height: 12)

                // Labels
                HStack {
                    Text(totalSpentThisMonth.asCurrency)
                        .font(DesignTokensV5.Typography.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                    Spacer()

                    if let budget = currentBudget {
                        Text("of \(budget.amount.asCurrency)")
                            .font(DesignTokensV5.Typography.body)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }
                }
            }

            // Remaining
            if let budget = currentBudget {
                let remaining = budget.amount - totalSpentThisMonth
                HStack {
                    Image(systemName: remaining >= 0 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(remaining >= 0 ? DesignTokensV5.Colors.positive : DesignTokensV5.Colors.negative)

                    Text(remaining >= 0
                         ? "\(remaining.asCurrency) remaining"
                         : "\(abs(remaining).asCurrency) over budget")
                        .font(DesignTokensV5.Typography.labelSmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }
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

            if recentExpenses.isEmpty {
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
                // Transaction list using ExpenseRowViewV5
                VStack(spacing: 0) {
                    ForEach(Array(recentExpenses.enumerated()), id: \.element.id) { index, expense in
                        ExpenseRowViewV5(expense: expense, isDarkMode: isDarkMode)

                        if index < recentExpenses.count - 1 {
                            Divider()
                                .background(DesignTokensV5.Colors.cardBorder(isDarkMode))
                                .padding(.leading, 52)
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    DashboardView()
        .modelContainer(for: [Expense.self, Category.self, Budget.self], inMemory: true)
}
