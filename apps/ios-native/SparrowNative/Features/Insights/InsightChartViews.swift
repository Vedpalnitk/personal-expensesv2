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
                                .font(LGTypography.meta)
                                .monospacedDigit()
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
                                .font(LGTypography.meta)
                                .monospacedDigit()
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
                                .font(LGTypography.meta)
                                .monospacedDigit()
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
                            .font(LGTypography.meta)
                            .foregroundStyle(LGColor.textSecondary)
                        Spacer()
                        Text(shortAmount(point.value))
                            .font(LGTypography.amountCompact)
                            .monospacedDigit()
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
                                .font(LGTypography.meta)
                                .monospacedDigit()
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
                                .font(LGTypography.meta)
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
                                .font(LGTypography.meta)
                                .monospacedDigit()
                                .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                        }
                    }
                }
            }
        }
    }
}

struct SpendingCalendarHeatmapChart: View {
    let points: [CalendarSpendPoint]

    private var maxSpend: Double { points.map(\.total).max() ?? 0 }
    private var heatmapPoints: [CalendarHeatmapPoint] {
        let orderedWeeks = Array(Set(points.map(\.weekOfMonth))).sorted()
        let weekMap = Dictionary(uniqueKeysWithValues: orderedWeeks.enumerated().map { ($1, $0 + 1) })

        return points.compactMap { point in
            guard let weekColumn = weekMap[point.weekOfMonth] else { return nil }
            let mondayBased = point.weekdayIndex == 1 ? 7 : point.weekdayIndex - 1
            return CalendarHeatmapPoint(
                date: point.date,
                weekColumn: weekColumn,
                weekdayRow: mondayBased,
                total: point.total
            )
        }
    }

    var body: some View {
        if points.isEmpty {
            EmptyChartState(message: "Calendar view is available once monthly spend exists.")
        } else {
            Chart(heatmapPoints) { point in
                RectangleMark(
                    x: .value("Week", point.weekColumn),
                    y: .value("Weekday", point.weekdayRow)
                )
                .foregroundStyle(cellColor(for: point.total))
                .accessibilityLabel(calendarAccessibilityLabel(for: point.date))
                .accessibilityValue(shortAmount(point.total))
            }
            .chartXScale(domain: 1...(heatmapPoints.map(\.weekColumn).max() ?? 1))
            .chartYScale(domain: 1...7)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 6)) { value in
                    AxisGridLine().foregroundStyle(.white.opacity(0.06))
                    AxisValueLabel {
                        if let week = value.as(Int.self) {
                            Text("W\(week)")
                                .font(LGTypography.meta)
                                .foregroundStyle(LGColor.textMuted)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(values: [1, 2, 3, 4, 5, 6, 7]) { value in
                    AxisGridLine().foregroundStyle(.white.opacity(0.06))
                    AxisValueLabel {
                        if let weekday = value.as(Int.self) {
                            Text(weekdayLabel(for: weekday))
                                .font(LGTypography.meta)
                                .foregroundStyle(LGColor.textMuted)
                        }
                    }
                }
            }
            .chartPlotStyle { plot in
                plot
                    .background(.white.opacity(0.02))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(.white.opacity(0.07), lineWidth: 0.8)
                    )
            }
        }
    }

    private func weekdayLabel(for mondayBasedIndex: Int) -> String {
        switch mondayBasedIndex {
        case 1: return "Mon"
        case 2: return "Tue"
        case 3: return "Wed"
        case 4: return "Thu"
        case 5: return "Fri"
        case 6: return "Sat"
        case 7: return "Sun"
        default: return ""
        }
    }

    private func calendarAccessibilityLabel(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.setLocalizedDateFormatFromTemplate("EEE d MMM")
        return formatter.string(from: date)
    }

    private func cellColor(for value: Double) -> Color {
        guard maxSpend > 0 else { return .white.opacity(0.08) }
        let normalized = min(max(value / maxSpend, 0), 1)
        let opacity = 0.12 + (normalized * 0.72)
        return LGColor.accent.opacity(opacity)
    }
}

struct SpendingSankeyChart: View {
    let links: [SankeyFlowLink]

    private let minLinkValue = 0.01
    private let nodeWidth: CGFloat = 12
    private let segmentSpacing: CGFloat = 6
    private let verticalInset: CGFloat = 14

    private var visibleLinks: [SankeyFlowLink] {
        links.filter { $0.value > minLinkValue }.sorted { $0.value > $1.value }
    }

    private var totalValue: Double {
        max(visibleLinks.reduce(0) { $0 + $1.value }, 0.0001)
    }

    var body: some View {
        if visibleLinks.isEmpty {
            EmptyChartState(message: "Sankey flow appears once category spend data is available.")
        } else {
            GeometryReader { proxy in
                let size = proxy.size
                let sourceX: CGFloat = 56
                let targetX: CGFloat = max(sourceX + 90, size.width - 74)
                let contentHeight = max(size.height - (verticalInset * 2), 1)
                let totalGap = CGFloat(max(visibleLinks.count - 1, 0)) * segmentSpacing
                let stackHeight = max(contentHeight - totalGap, 1)

                let heights = visibleLinks.map { CGFloat($0.value / totalValue) * stackHeight }
                let sourceHeight = heights.reduce(0, +) + totalGap

                ZStack(alignment: .topLeading) {
                    Rectangle()
                        .fill(LGColor.success.opacity(0.8))
                        .frame(width: nodeWidth, height: sourceHeight)
                        .cornerRadius(4)
                        .position(
                            x: sourceX + (nodeWidth / 2),
                            y: verticalInset + (sourceHeight / 2)
                        )

                    Text("Outflow")
                        .font(LGTypography.meta)
                        .foregroundStyle(LGColor.textSecondary)
                        .position(x: sourceX - 18, y: verticalInset - 4)

                    ForEach(Array(visibleLinks.enumerated()), id: \.element.id) { index, link in
                        let sourceTop = segmentTopY(heights: heights, index: index)
                        let sourceBottom = sourceTop + heights[index]
                        let targetTop = sourceTop
                        let targetBottom = targetTop + heights[index]
                        let bandColor = sankeyColor(for: index)

                        SankeyBandShape(
                            sourceX: sourceX + nodeWidth,
                            sourceTop: sourceTop,
                            sourceBottom: sourceBottom,
                            targetX: targetX,
                            targetTop: targetTop,
                            targetBottom: targetBottom
                        )
                        .fill(
                            LinearGradient(
                                colors: [LGColor.success.opacity(0.5), bandColor.opacity(0.72)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )

                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(bandColor.opacity(0.85))
                            .frame(width: nodeWidth, height: heights[index])
                            .position(
                                x: targetX + (nodeWidth / 2),
                                y: targetTop + (heights[index] / 2)
                            )

                        VStack(alignment: .leading, spacing: 1) {
                            Text(link.target)
                                .font(LGTypography.meta)
                                .foregroundStyle(LGColor.textSecondary)
                                .lineLimit(1)
                            Text(shortAmount(link.value))
                                .font(LGTypography.amountCompact)
                                .foregroundStyle(LGColor.textPrimary)
                                .monospacedDigit()
                        }
                        .position(
                            x: min(targetX + 74, size.width - 20),
                            y: targetTop + (heights[index] / 2)
                        )
                    }
                }
            }
        }
    }

    private func segmentTopY(heights: [CGFloat], index: Int) -> CGFloat {
        let prior = heights.prefix(index).reduce(0, +)
        let priorSpacing = CGFloat(index) * segmentSpacing
        return verticalInset + prior + priorSpacing
    }

    private func sankeyColor(for index: Int) -> Color {
        let palette: [Color] = [
            LGColor.accent,
            LGColor.accentAlt,
            LGColor.warning,
            LGColor.success,
            LGColor.danger,
            .mint
        ]
        return palette[index % palette.count]
    }
}

private struct CalendarHeatmapPoint: Identifiable {
    let date: Date
    let weekColumn: Int
    let weekdayRow: Int
    let total: Double

    var id: String { "\(date.timeIntervalSince1970)" }
}

private struct SankeyBandShape: Shape {
    let sourceX: CGFloat
    let sourceTop: CGFloat
    let sourceBottom: CGFloat
    let targetX: CGFloat
    let targetTop: CGFloat
    let targetBottom: CGFloat

    func path(in rect: CGRect) -> Path {
        let controlOffset = max((targetX - sourceX) * 0.45, 18)

        var path = Path()
        path.move(to: CGPoint(x: sourceX, y: sourceTop))
        path.addCurve(
            to: CGPoint(x: targetX, y: targetTop),
            control1: CGPoint(x: sourceX + controlOffset, y: sourceTop),
            control2: CGPoint(x: targetX - controlOffset, y: targetTop)
        )
        path.addLine(to: CGPoint(x: targetX, y: targetBottom))
        path.addCurve(
            to: CGPoint(x: sourceX, y: sourceBottom),
            control1: CGPoint(x: targetX - controlOffset, y: targetBottom),
            control2: CGPoint(x: sourceX + controlOffset, y: sourceBottom)
        )
        path.closeSubpath()

        return path
    }
}

struct EmptyChartState: View {
    let message: String

    var body: some View {
        Text(message)
            .font(LGTypography.meta)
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
