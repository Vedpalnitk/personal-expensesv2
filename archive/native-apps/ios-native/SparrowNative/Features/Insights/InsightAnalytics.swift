import Foundation

struct MonthlyTrendPoint: Identifiable {
    let monthStart: Date
    let monthLabel: String
    let income: Double
    let expense: Double

    var net: Double { income - expense }
    var id: String { monthLabel }
}

struct CategorySpendPoint: Identifiable {
    let category: String
    let total: Double

    var id: String { category }
}

struct InvestmentMixPoint: Identifiable {
    let label: String
    let value: Double

    var id: String { label }
}

struct WeekdaySpendPoint: Identifiable {
    let weekdayIndex: Int
    let label: String
    let total: Double

    var id: Int { weekdayIndex }
}

struct CalendarSpendPoint: Identifiable {
    let date: Date
    let weekdayIndex: Int
    let weekOfMonth: Int
    let total: Double

    var id: String { "\(date.timeIntervalSince1970)" }
}

struct CategorySpike {
    let category: String
    let delta: Double
}

struct SankeyFlowLink: Identifiable {
    let source: String
    let target: String
    let value: Double

    var id: String { "\(source)->\(target)" }
}

enum InsightAnalytics {
    private static let calendar = Calendar(identifier: .gregorian)

    private static let isoWithFractionalSeconds: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    private static let fallbackDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let monthLabelFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale.current
        formatter.dateFormat = "MMM"
        return formatter
    }()

    static func monthlySeries(entries: [LedgerEntry], months: Int = 6) -> [MonthlyTrendPoint] {
        guard months > 0 else { return [] }
        let now = Date()
        guard let currentMonthStart = startOfMonth(for: now) else { return [] }

        let monthStarts = (0..<months).reversed().compactMap {
            calendar.date(byAdding: .month, value: -$0, to: currentMonthStart)
        }
        let allowedMonthSet = Set(monthStarts)

        var incomeByMonth: [Date: Double] = [:]
        var expenseByMonth: [Date: Double] = [:]

        for entry in entries {
            guard
                let date = parsedDate(from: entry.dateLabel),
                let monthStart = startOfMonth(for: date),
                allowedMonthSet.contains(monthStart)
            else {
                continue
            }

            switch (entry.kind ?? "").uppercased() {
            case "INCOME":
                incomeByMonth[monthStart, default: 0] += abs(entry.amount)
            case "EXPENSE", "INVESTMENT":
                expenseByMonth[monthStart, default: 0] += abs(entry.amount)
            default:
                break
            }
        }

        return monthStarts.map { monthStart in
            MonthlyTrendPoint(
                monthStart: monthStart,
                monthLabel: monthLabelFormatter.string(from: monthStart),
                income: incomeByMonth[monthStart, default: 0],
                expense: expenseByMonth[monthStart, default: 0]
            )
        }
    }

    static func categoryTotals(entries: [LedgerEntry], months: Int = 3, limit: Int = 6) -> [CategorySpendPoint] {
        let monthly = monthlySeries(entries: entries, months: max(months, 1))
        guard let fromDate = monthly.first?.monthStart else { return [] }

        var totals: [String: Double] = [:]
        for entry in entries {
            guard
                let date = parsedDate(from: entry.dateLabel),
                date >= fromDate,
                ["EXPENSE", "INVESTMENT"].contains((entry.kind ?? "").uppercased())
            else {
                continue
            }
            totals[entry.category, default: 0] += abs(entry.amount)
        }

        return totals
            .map { CategorySpendPoint(category: $0.key, total: $0.value) }
            .sorted { $0.total > $1.total }
            .prefix(limit)
            .map { $0 }
    }

    static func investmentMix(entries: [LedgerEntry]) -> [InvestmentMixPoint] {
        let investmentEntries = entries.filter { ($0.kind ?? "").uppercased() == "INVESTMENT" }
        let source = investmentEntries.isEmpty ? entries.filter { ($0.kind ?? "").uppercased() == "EXPENSE" } : investmentEntries

        var totals: [String: Double] = [:]
        for entry in source {
            totals[entry.category, default: 0] += abs(entry.amount)
        }

        let sorted = totals.sorted { $0.value > $1.value }
        let top = sorted.prefix(5).map { InvestmentMixPoint(label: $0.key, value: $0.value) }
        guard sorted.count > 5 else { return top }

        let otherValue = sorted.dropFirst(5).reduce(0) { $0 + $1.value }
        return top + [InvestmentMixPoint(label: "Other", value: otherValue)]
    }

    static func weekdaySeries(entries: [LedgerEntry]) -> [WeekdaySpendPoint] {
        var totalsByWeekday: [Int: Double] = [:]
        for entry in entries {
            guard
                let date = parsedDate(from: entry.dateLabel),
                ["EXPENSE", "INVESTMENT"].contains((entry.kind ?? "").uppercased())
            else {
                continue
            }
            let weekday = calendar.component(.weekday, from: date)
            totalsByWeekday[weekday, default: 0] += abs(entry.amount)
        }

        let weekdayLabels = calendar.shortWeekdaySymbols
        let mondayFirstOrder = [2, 3, 4, 5, 6, 7, 1]
        return mondayFirstOrder.map { weekday in
            let label = weekdayLabels[max(0, min(weekdayLabels.count - 1, weekday - 1))]
            return WeekdaySpendPoint(
                weekdayIndex: weekday,
                label: label,
                total: totalsByWeekday[weekday, default: 0]
            )
        }
    }

    static func spendingCalendar(entries: [LedgerEntry], in monthDate: Date = Date()) -> [CalendarSpendPoint] {
        guard
            let monthStart = startOfMonth(for: monthDate),
            let dayRange = calendar.range(of: .day, in: .month, for: monthStart)
        else {
            return []
        }

        var totalsByDay: [Int: Double] = [:]
        for entry in entries {
            guard
                let date = parsedDate(from: entry.dateLabel),
                calendar.isDate(date, equalTo: monthStart, toGranularity: .month),
                ["EXPENSE", "INVESTMENT"].contains((entry.kind ?? "").uppercased())
            else {
                continue
            }
            let day = calendar.component(.day, from: date)
            totalsByDay[day, default: 0] += abs(entry.amount)
        }

        return dayRange.compactMap { day -> CalendarSpendPoint? in
            guard let date = calendar.date(bySetting: .day, value: day, of: monthStart) else { return nil }
            return CalendarSpendPoint(
                date: date,
                weekdayIndex: calendar.component(.weekday, from: date),
                weekOfMonth: calendar.component(.weekOfMonth, from: date),
                total: totalsByDay[day, default: 0]
            )
        }
    }

    static func monthlyExpenseAverage(entries: [LedgerEntry], months: Int = 3) -> Double {
        let points = monthlySeries(entries: entries, months: max(months, 1))
        guard !points.isEmpty else { return 0 }
        let total = points.reduce(0) { $0 + $1.expense }
        return total / Double(points.count)
    }

    static func cashRunwayMonths(cashPosition: Double, averageMonthlyExpense: Double) -> Double {
        guard averageMonthlyExpense > 0 else { return 0 }
        return cashPosition / averageMonthlyExpense
    }

    static func categorySpike(entries: [LedgerEntry]) -> CategorySpike? {
        let points = monthlySeries(entries: entries, months: 2)
        guard points.count == 2 else { return nil }

        guard
            let currentMonthStart = points.last?.monthStart,
            let previousMonthStart = points.first?.monthStart
        else {
            return nil
        }

        var previousTotals: [String: Double] = [:]
        var currentTotals: [String: Double] = [:]

        for entry in entries {
            guard
                let date = parsedDate(from: entry.dateLabel),
                ["EXPENSE", "INVESTMENT"].contains((entry.kind ?? "").uppercased()),
                let monthStart = startOfMonth(for: date)
            else {
                continue
            }

            if monthStart == previousMonthStart {
                previousTotals[entry.category, default: 0] += abs(entry.amount)
            } else if monthStart == currentMonthStart {
                currentTotals[entry.category, default: 0] += abs(entry.amount)
            }
        }

        var bestSpike: CategorySpike?
        let allCategories = Set(previousTotals.keys).union(currentTotals.keys)
        for category in allCategories {
            let delta = currentTotals[category, default: 0] - previousTotals[category, default: 0]
            guard delta > 0 else { continue }
            if bestSpike == nil || delta > bestSpike!.delta {
                bestSpike = CategorySpike(category: category, delta: delta)
            }
        }
        return bestSpike
    }

    static func spendingSankeyLinks(entries: [LedgerEntry], months: Int = 3, limit: Int = 6) -> [SankeyFlowLink] {
        let monthly = monthlySeries(entries: entries, months: max(months, 1))
        guard let fromDate = monthly.first?.monthStart else { return [] }

        var totals: [String: Double] = [:]
        for entry in entries {
            guard
                let date = parsedDate(from: entry.dateLabel),
                date >= fromDate,
                ["EXPENSE", "INVESTMENT"].contains((entry.kind ?? "").uppercased())
            else {
                continue
            }
            totals[entry.category, default: 0] += abs(entry.amount)
        }

        let sorted = totals.sorted { $0.value > $1.value }
        guard !sorted.isEmpty else { return [] }

        let top = Array(sorted.prefix(max(limit - 1, 1)))
        let otherTotal = sorted.dropFirst(top.count).reduce(0.0) { $0 + $1.value }

        var links = top.map {
            SankeyFlowLink(source: "Total Outflow", target: $0.key, value: $0.value)
        }

        if otherTotal > 0 {
            links.append(SankeyFlowLink(source: "Total Outflow", target: "Other", value: otherTotal))
        }

        return links
    }

    static func parsedDate(from raw: String) -> Date? {
        if let parsed = isoWithFractionalSeconds.date(from: raw) { return parsed }
        if let parsed = isoFormatter.date(from: raw) { return parsed }
        return fallbackDateFormatter.date(from: raw)
    }

    private static func startOfMonth(for date: Date) -> Date? {
        let components = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: components)
    }
}
