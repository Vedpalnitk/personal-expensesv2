//
//  AnalyticsView.swift
//  SparrowExpenses
//
//  Updated with V5 Design System - Day/Night Theme

import SwiftUI
import SwiftData
import Charts

struct AnalyticsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @Query private var categories: [Category]

    @State private var selectedTimeRange: TimeRange = .month

    private var isDarkMode: Bool { colorScheme == .dark }

    private var accentCyan: Color { DesignTokensV6.Accent.primary(isDarkMode) }
    private var accentPurple: Color { DesignTokensV6.Accent.secondary(isDarkMode) }

    enum TimeRange: String, CaseIterable {
        case week = "Week"
        case month = "Month"
        case year = "Year"
    }

    private var filteredExpenses: [Expense] {
        let now = Date()
        let startDate: Date

        switch selectedTimeRange {
        case .week:
            startDate = Calendar.current.date(byAdding: .day, value: -7, to: now) ?? now
        case .month:
            startDate = Calendar.current.date(byAdding: .month, value: -1, to: now) ?? now
        case .year:
            startDate = Calendar.current.date(byAdding: .year, value: -1, to: now) ?? now
        }

        return expenses.filter { $0.date >= startDate }
    }

    private var totalSpent: Double {
        filteredExpenses.reduce(0) { $0 + $1.amount }
    }

    private var expensesByCategory: [(Category, Double)] {
        var result: [(Category, Double)] = []
        for category in categories {
            let total = filteredExpenses
                .filter { $0.category?.id == category.id }
                .reduce(0) { $0 + $1.amount }
            if total > 0 {
                result.append((category, total))
            }
        }
        return result.sorted { $0.1 > $1.1 }
    }

    private var dailyExpenses: [(Date, Double)] {
        let grouped = Dictionary(grouping: filteredExpenses) { expense in
            Calendar.current.startOfDay(for: expense.date)
        }
        return grouped.map { (date, expenses) in
            (date, expenses.reduce(0) { $0 + $1.amount })
        }.sorted { $0.0 < $1.0 }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // V5 Background
                V6Background(isDarkMode: isDarkMode)

                ScrollView {
                    VStack(spacing: 20) {
                        // Time Range Picker
                        v5SegmentedPicker

                        // Total Summary
                        summaryCard

                        // Spending Trend Chart
                        if !dailyExpenses.isEmpty {
                            spendingTrendChart
                        }

                        // Category Breakdown
                        if !expensesByCategory.isEmpty {
                            categoryBreakdown
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Analytics")
            .toolbarColorScheme(isDarkMode ? .dark : .light, for: .navigationBar)
        }
    }

    // MARK: - V5 Segmented Picker
    private var v5SegmentedPicker: some View {
        HStack(spacing: 8) {
            ForEach(TimeRange.allCases, id: \.self) { range in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTimeRange = range
                    }
                } label: {
                    Text(range.rawValue)
                        .font(DesignTokensV6.Typography.label)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background {
                            if selectedTimeRange == range {
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [accentCyan, accentPurple],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            } else {
                                Capsule()
                                    .fill(DesignTokensV6.Colors.cardBackground(isDarkMode))
                            }
                        }
                        .foregroundStyle(
                            selectedTimeRange == range
                                ? .white
                                : DesignTokensV6.Colors.foreground(isDarkMode)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background {
            Capsule()
                .fill(DesignTokensV6.Colors.cardBackground(isDarkMode).opacity(0.5))
        }
    }

    // MARK: - Summary Card (V5)
    private var summaryCard: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .graphite) {
            VStack(spacing: 10) {
                Text("TOTAL SPENT")
                    .font(DesignTokensV6.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                Text(totalSpent.asCurrency)
                    .font(DesignTokensV6.Typography.displayLarge)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                HStack(spacing: 8) {
                    Text("This \(selectedTimeRange.rawValue.lowercased())")
                    Text("•")
                    Text("\(filteredExpenses.count) transactions")
                }
                .font(DesignTokensV6.Typography.bodySmall)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Spending Trend Chart (V5)
    private var spendingTrendChart: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: isDarkMode ? .graphite : .aurora) {
            VStack(alignment: .leading, spacing: 14) {
                Text("SPENDING TREND")
                    .font(DesignTokensV6.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                Chart(dailyExpenses, id: \.0) { item in
                    AreaMark(
                        x: .value("Date", item.0),
                        y: .value("Amount", item.1)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                accentCyan.opacity(0.3),
                                accentPurple.opacity(0.15),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Date", item.0),
                        y: .value("Amount", item.1)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [accentCyan, accentPurple],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Date", item.0),
                        y: .value("Amount", item.1)
                    )
                    .foregroundStyle(accentCyan)
                    .symbolSize(30)
                }
                .frame(height: 200)
                .chartXAxis {
                    AxisMarks(values: .automatic) { _ in
                        AxisGridLine()
                            .foregroundStyle(DesignTokensV6.Colors.glassBorder(isDarkMode))
                        AxisValueLabel(format: .dateTime.day().month(.abbreviated))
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

    // MARK: - Category Breakdown (V5)
    private var categoryBreakdown: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .graphite) {
            VStack(alignment: .leading, spacing: 14) {
                Text("BY CATEGORY")
                    .font(DesignTokensV6.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                VStack(spacing: 0) {
                    ForEach(Array(expensesByCategory.enumerated()), id: \.element.0.id) { index, item in
                        let (category, amount) = item

                        HStack(spacing: 12) {
                            // Category Icon
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            category.color.opacity(isDarkMode ? 0.35 : 0.30),
                                            category.color.opacity(isDarkMode ? 0.15 : 0.12)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 36, height: 36)
                                .overlay {
                                    Image(systemName: category.icon)
                                        .font(DesignTokensV6.Typography.custom(size: 14, weight: .light))
                                        .foregroundStyle(category.color)
                                }

                            Text(category.name)
                                .font(DesignTokensV6.Typography.body)
                                .fontWeight(.light)
                                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                            Spacer()

                            Text(amount.asCurrency)
                                .font(DesignTokensV6.Typography.body)
                                .fontWeight(.light)
                                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                            Text(String(format: "%.0f%%", (amount / totalSpent) * 100))
                                .font(DesignTokensV6.Typography.label)
                                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                                .frame(width: 38, alignment: .trailing)
                        }
                        .padding(.vertical, 10)

                        if index < expensesByCategory.count - 1 {
                            Divider()
                                .background(DesignTokensV6.Colors.glassBorder(isDarkMode))
                                .padding(.leading, 48)
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    AnalyticsView()
        .modelContainer(for: [Expense.self, Category.self], inMemory: true)
}
