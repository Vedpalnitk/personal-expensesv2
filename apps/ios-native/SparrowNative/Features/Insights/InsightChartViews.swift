import Charts
import SwiftUI

struct IncomeExpenseChart: View {
    let points: [MonthlyTrendPoint]

    var body: some View {
        if points.allSatisfy({ $0.income == 0 && $0.expense == 0 }) {
            EmptyChartState(message: "Add income and expense entries to unlock trend charts.")
        } else {
            Chart(points) { point in
                AreaMark(
                    x: .value("Month", point.monthStart, unit: .month),
                    y: .value("Income", point.income)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(LGColor.success.opacity(0.18))

                LineMark(
                    x: .value("Month", point.monthStart, unit: .month),
                    y: .value("Income", point.income)
                )
                .interpolationMethod(.catmullRom)
                .lineStyle(.init(lineWidth: 2))
                .foregroundStyle(LGColor.success)

                LineMark(
                    x: .value("Month", point.monthStart, unit: .month),
                    y: .value("Expense", point.expense)
                )
                .interpolationMethod(.catmullRom)
                .lineStyle(.init(lineWidth: 2))
                .foregroundStyle(LGColor.danger)
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine(stroke: .init(lineWidth: 0.7))
                        .foregroundStyle(.white.opacity(0.15))
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(shortAmount(amount))
                                .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                                .font(.caption2)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { value in
                    AxisGridLine().foregroundStyle(.white.opacity(0.08))
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                        .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                }
            }
            .chartLegend(position: .top, alignment: .leading)
        }
    }
}

struct ExpenseTimelineChart: View {
    let points: [MonthlyTrendPoint]

    var body: some View {
        if points.allSatisfy({ $0.expense == 0 }) {
            EmptyChartState(message: "Expense timeline will appear after entries are added.")
        } else {
            Chart(points) { point in
                BarMark(
                    x: .value("Month", point.monthStart, unit: .month),
                    y: .value("Expense", point.expense)
                )
                .cornerRadius(6)
                .foregroundStyle(
                    LinearGradient(
                        colors: [LGColor.accent.opacity(0.95), LGColor.accentAlt.opacity(0.9)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine(stroke: .init(lineWidth: 0.7))
                        .foregroundStyle(.white.opacity(0.15))
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(shortAmount(amount))
                                .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                                .font(.caption2)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { value in
                    AxisGridLine().foregroundStyle(.white.opacity(0.08))
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                        .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                }
            }
        }
    }
}

struct CashflowBridgeChart: View {
    let points: [MonthlyTrendPoint]

    var body: some View {
        if points.allSatisfy({ $0.net == 0 }) {
            EmptyChartState(message: "Cashflow bridge requires at least one month of activity.")
        } else {
            Chart(points) { point in
                BarMark(
                    x: .value("Month", point.monthStart, unit: .month),
                    y: .value("Net", point.net)
                )
                .cornerRadius(6)
                .foregroundStyle(point.net >= 0 ? LGColor.success : LGColor.danger)
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine(stroke: .init(lineWidth: 0.7))
                        .foregroundStyle(.white.opacity(0.15))
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(signedShortAmount(amount))
                                .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                                .font(.caption2)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { value in
                    AxisGridLine().foregroundStyle(.white.opacity(0.08))
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                        .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                }
            }
            .chartPlotStyle { plot in
                plot.background(.white.opacity(0.02))
            }
        }
    }
}

struct InvestmentMixDonutChart: View {
    let points: [InvestmentMixPoint]

    var body: some View {
        if points.isEmpty {
            EmptyChartState(message: "Investment mix appears once investment entries are logged.")
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Chart(points) { point in
                    SectorMark(
                        angle: .value("Amount", point.value),
                        innerRadius: .ratio(0.58),
                        angularInset: 1.2
                    )
                    .foregroundStyle(by: .value("Category", point.label))
                }
                .chartLegend(.hidden)

                ForEach(points) { point in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(.white.opacity(0.72))
                            .frame(width: 6, height: 6)
                        Text(point.label)
                            .font(.caption2)
                            .foregroundStyle(LGColor.textSecondary)
                        Spacer()
                        Text(shortAmount(point.value))
                            .font(.caption2)
                            .foregroundStyle(LGColor.textPrimary)
                    }
                }
            }
        }
    }
}

struct CategorySpendBarChart: View {
    let points: [CategorySpendPoint]

    var body: some View {
        if points.isEmpty {
            EmptyChartState(message: "Category distribution appears after spend data is available.")
        } else {
            Chart(points) { point in
                BarMark(
                    x: .value("Amount", point.total),
                    y: .value("Category", point.category)
                )
                .cornerRadius(5)
                .foregroundStyle(
                    LinearGradient(
                        colors: [LGColor.accentAlt.opacity(0.9), LGColor.accent.opacity(0.9)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
            }
            .chartXAxis {
                AxisMarks { value in
                    AxisGridLine().foregroundStyle(.white.opacity(0.08))
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(shortAmount(amount))
                                .font(.caption2)
                                .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let category = value.as(String.self) {
                            Text(category)
                                .lineLimit(1)
                                .font(.caption2)
                                .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                        }
                    }
                }
            }
        }
    }
}

struct WeeklySpendChart: View {
    let points: [WeekdaySpendPoint]

    var body: some View {
        if points.allSatisfy({ $0.total == 0 }) {
            EmptyChartState(message: "Weekly rhythm appears once expenses are tracked.")
        } else {
            Chart(points) { point in
                BarMark(
                    x: .value("Day", point.label),
                    y: .value("Spend", point.total)
                )
                .cornerRadius(5)
                .foregroundStyle(
                    LinearGradient(
                        colors: [LGColor.success.opacity(0.95), LGColor.accent.opacity(0.9)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine().foregroundStyle(.white.opacity(0.1))
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(shortAmount(amount))
                                .font(.caption2)
                                .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                        }
                    }
                }
            }
        }
    }
}

struct SpendingCalendarGrid: View {
    let points: [CalendarSpendPoint]

    private let columns = Array(repeating: GridItem(.flexible(minimum: 18), spacing: 5), count: 7)
    private var maxSpend: Double { points.map(\.total).max() ?? 0 }

    var body: some View {
        if points.isEmpty {
            EmptyChartState(message: "Calendar view is available once monthly spend exists.")
        } else {
            VStack(alignment: .leading, spacing: 8) {
                let weekdayLabels = ["M", "T", "W", "T", "F", "S", "S"]
                HStack(spacing: 5) {
                    ForEach(weekdayLabels, id: \.self) { label in
                        Text(label)
                            .font(.caption2)
                            .foregroundStyle(LGColor.textMuted)
                            .frame(maxWidth: .infinity)
                    }
                }

                LazyVGrid(columns: columns, spacing: 5) {
                    let leadingSpacers = leadingPlaceholderCount
                    ForEach(0..<leadingSpacers, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(.clear)
                            .frame(height: 16)
                    }

                    ForEach(points) { point in
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(cellColor(for: point.total))
                            .frame(height: 16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .stroke(.white.opacity(0.09), lineWidth: 0.6)
                            )
                            .accessibilityLabel("\(point.total, format: .number.precision(.fractionLength(0)))")
                    }
                }
            }
        }
    }

    private var leadingPlaceholderCount: Int {
        guard let first = points.first else { return 0 }
        let mondayBased = first.weekdayIndex == 1 ? 7 : first.weekdayIndex - 1
        return max(0, mondayBased - 1)
    }

    private func cellColor(for value: Double) -> Color {
        guard maxSpend > 0 else { return .white.opacity(0.08) }
        let normalized = min(max(value / maxSpend, 0), 1)
        let opacity = 0.12 + (normalized * 0.72)
        return LGColor.accent.opacity(opacity)
    }
}

struct EmptyChartState: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.caption)
            .foregroundStyle(LGColor.textSecondary.opacity(0.86))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
    }
}

private func shortAmount(_ amount: Double) -> String {
    let absAmount = abs(amount)
    if absAmount >= 1_000_000 {
        return String(format: "%.1fM", absAmount / 1_000_000)
    }
    if absAmount >= 1_000 {
        return String(format: "%.1fK", absAmount / 1_000)
    }
    return String(format: "%.0f", absAmount)
}

private func signedShortAmount(_ amount: Double) -> String {
    let prefix = amount < 0 ? "-" : "+"
    return prefix + shortAmount(amount)
}
