import Charts
import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedNetWorthCurrency: String?

    private var recentEntries: [LedgerEntry] {
        Array(appState.ledgerEntries.prefix(6))
    }

    private var monthlyPoints: [MonthlyTrendPoint] {
        InsightAnalytics.monthlySeries(entries: appState.ledgerEntries, months: 6)
    }

    private var categoryPoints: [CategorySpendPoint] {
        InsightAnalytics.categoryTotals(entries: appState.ledgerEntries, months: 3, limit: 5)
    }

    private var activeCurrencies: [String] {
        var currencies = [appState.currencyPreferences.baseCurrency]
        if
            let secondary = appState.currencyPreferences.displayCurrency,
            !secondary.isEmpty,
            secondary != appState.currencyPreferences.baseCurrency
        {
            currencies.append(secondary)
        }
        return currencies
    }

    private var netWorthTiles: [NetWorthTile] {
        let months = monthStarts(count: 6)
        return activeCurrencies.map { currency in
            let cash = appState.accounts.reduce(0.0) { partial, account in
                guard account.currency == currency else { return partial }
                return partial + account.balance.available
            }

            let net = cash
            let values = netWorthTrendValues(for: currency, monthStarts: months, currentNet: net)
            return NetWorthTile(
                currency: currency,
                cash: cash,
                due: 0,
                net: net,
                trendValues: values
            )
        }
    }

    private var activeNetWorthCurrency: String {
        if let selectedNetWorthCurrency, activeCurrencies.contains(selectedNetWorthCurrency) {
            return selectedNetWorthCurrency
        }
        return activeCurrencies.first ?? appState.currencyPreferences.baseCurrency
    }

    private var visibleNetWorthTiles: [NetWorthTile] {
        guard let tile = netWorthTiles.first(where: { $0.currency == activeNetWorthCurrency }) else {
            return []
        }
        return [tile]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 8) {
                            LGPill(text: "Dashboard")
                            Spacer()
                        }

                        LGPanel(
                            title: AppCopy.Dashboard.overallNetWorthTitle,
                            subtitle: AppCopy.Dashboard.overallNetWorthSubtitle,
                            variant: .cobalt,
                            titleWeight: .semibold
                        ) {
                            Group {
                                if let tile = visibleNetWorthTiles.first {
                                    netWorthTileView(tile)
                                } else {
                                    Text("No net worth data yet.")
                                        .foregroundStyle(LGColor.textSecondary.opacity(0.85))
                                }
                            }
                            .animation(.easeInOut(duration: 0.2), value: activeNetWorthCurrency)
                        }
                        .overlay(alignment: .topTrailing) {
                            Group {
                                if activeCurrencies.count > 1 {
                                    currencySwitchPill()
                                } else if let onlyCurrency = activeCurrencies.first {
                                    currencyStaticPill(onlyCurrency)
                                }
                            }
                            .padding(.top, 12)
                            .padding(.trailing, 14)
                        }

                        LGPanel(
                            title: AppCopy.Dashboard.smartInsightsTitle,
                            subtitle: AppCopy.Dashboard.smartInsightsSubtitle,
                            variant: .midnight,
                            titleWeight: .semibold
                        ) {
                            Text(insightText)
                                .foregroundStyle(LGColor.textPrimary.opacity(0.94))
                                .font(LGTypography.body)
                        }

                        LGPanel(
                            title: AppCopy.Insights.incomeVsExpense,
                            subtitle: "Monthly comparison from ledger history",
                            variant: .graphite,
                            titleWeight: .semibold
                        ) {
                            IncomeExpenseChart(points: monthlyPoints)
                                .frame(height: 210)
                        }

                        LGPanel(
                            title: AppCopy.Insights.categoryTreemap,
                            subtitle: "Top spend categories (last 3 months)",
                            variant: .aurora,
                            titleWeight: .semibold
                        ) {
                            CategorySpendBarChart(points: categoryPoints)
                                .frame(height: 200)
                        }

                        HStack(alignment: .top, spacing: 12) {
                            LGPanel(
                                title: AppCopy.Dashboard.moneyflowSummaryTitle,
                                subtitle: AppCopy.Dashboard.moneyflowSummarySubtitle,
                                variant: .aurora,
                                titleWeight: .semibold
                            ) {
                                ValueLine(label: "Total inflow", value: formatAmount(appState.dashboardSnapshot.monthIncome))
                                ValueLine(label: "Total outflow", value: formatAmount(appState.dashboardSnapshot.monthExpense))
                                ValueLine(label: "Net", value: signedAmount(appState.dashboardSnapshot.netDelta), emphasized: true)
                            }

                            LGPanel(
                                title: AppCopy.Dashboard.goalsProgressTitle,
                                subtitle: AppCopy.Dashboard.goalsProgressSubtitle,
                                variant: .rose,
                                titleWeight: .semibold
                            ) {
                                Text("No goals added yet.")
                                    .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                                    .font(LGTypography.meta)
                                Text("Add goals in Plan to track milestones.")
                                    .foregroundStyle(LGColor.textMuted)
                                    .font(LGTypography.caption)
                            }
                        }

                        LGPanel(
                            title: AppCopy.Dashboard.recentTransactionsTitle,
                            subtitle: AppCopy.Dashboard.recentTransactionsSubtitle,
                            variant: .graphite,
                            titleWeight: .semibold
                        ) {
                            if recentEntries.isEmpty {
                                Text("No activity yet.")
                                    .foregroundStyle(LGColor.textSecondary.opacity(0.8))
                            } else {
                                ForEach(recentEntries) { entry in
                                    HStack(alignment: .top) {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(entry.description)
                                                .foregroundStyle(LGColor.textPrimary)
                                                .lineLimit(1)
                                            Text(entry.category)
                                                .font(LGTypography.meta)
                                                .foregroundStyle(LGColor.textMuted)
                                        }
                                        Spacer()
                                        Text(signedAmount(entry.signedAmount))
                                            .foregroundStyle(LGColor.textPrimary)
                                            .font(LGTypography.amountCompact)
                                            .monospacedDigit()
                                    }
                                    .padding(.vertical, 2)

                                    if entry.id != recentEntries.last?.id {
                                        Divider().overlay(LGColor.border10)
                                    }
                                }
                            }
                        }

                        if let dataError = appState.dataError {
                            Text(dataError)
                                .font(LGTypography.meta)
                                .foregroundStyle(LGColor.warning)
                        }
                    }
                    .padding(16)
                }
                .refreshable {
                    await appState.refreshDashboardData()
                }
            }
            .navigationTitle("Home")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Text(appState.activeFolioName ?? appState.selectedAccountScope)
                        .font(LGTypography.caption)
                        .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                }
            }
        }
    }

    private var insightText: String {
        if appState.dashboardSnapshot.netDelta < 0 {
            return "Spend is running above inflow this month. Review discretionary categories and adjust budget targets."
        }
        if appState.dashboardSnapshot.monthExpense > 0 {
            return "Net positive month so far. Route surplus toward high-priority goals in Plan."
        }
        return "Add transactions from Quick Actions to generate personalized Smart Insights."
    }

    private func netWorthTileView(_ tile: NetWorthTile) -> some View {
        let isPositive = tile.monthOverMonthDelta >= 0
        let deltaValue = String(format: "%.1f", tile.monthOverMonthPercent)
        let deltaText = "\(isPositive ? "+" : "")\(deltaValue)% · MoM"

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                Text(tile.currency)
                    .font(LGTypography.caption)
                    .tracking(1.2)
                    .foregroundStyle(LGColor.textSecondary.opacity(0.95))

                Spacer()

                Text(deltaText)
                    .font(LGTypography.chip)
                    .foregroundStyle(isPositive ? LGColor.success : LGColor.danger)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background((isPositive ? LGColor.success : LGColor.danger).opacity(0.20))
                    .clipShape(Capsule())
            }

            Text(formatAmount(tile.net, currencyCode: tile.currency))
                .font(LGTypography.amount)
                .monospacedDigit()
                .foregroundStyle(LGColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            Text(
                "Cash \(formatAmount(tile.cash, currencyCode: tile.currency)) · " +
                "Liabilities \(formatAmount(tile.due, currencyCode: tile.currency))"
            )
            .font(LGTypography.meta)
            .foregroundStyle(LGColor.textSecondary.opacity(0.86))
            .lineLimit(2)

            NetWorthSparklineChart(values: tile.trendValues)
                .frame(height: 60)
        }
        .padding(12)
    }

    private func currencySwitchPill() -> some View {
        return Button {
            switchCurrency()
        } label: {
            HStack(spacing: 6) {
                Text(activeNetWorthCurrency)
                    .font(LGTypography.control)
                    .tracking(1.0)
                    .foregroundStyle(LGColor.textPrimary)

                Image(systemName: "arrow.left.arrow.right")
                    .font(LGTypography.caption.weight(.semibold))
                    .foregroundStyle(LGColor.textSecondary.opacity(0.95))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(LGColor.surface10)
            .overlay(
                Capsule()
                    .stroke(LGColor.border30, lineWidth: 1)
            )
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func currencyStaticPill(_ currency: String) -> some View {
        Text(currency)
            .font(LGTypography.control)
            .tracking(1.0)
            .foregroundStyle(LGColor.textPrimary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(LGColor.surface10)
            .overlay(
                Capsule()
                    .stroke(LGColor.border30, lineWidth: 1)
            )
            .clipShape(Capsule())
    }

    private func switchCurrency() {
        guard activeCurrencies.count > 1 else { return }
        let current = activeNetWorthCurrency
        guard let currentIndex = activeCurrencies.firstIndex(of: current) else {
            selectedNetWorthCurrency = activeCurrencies.first
            return
        }
        let nextIndex = (currentIndex + 1) % activeCurrencies.count
        selectedNetWorthCurrency = activeCurrencies[nextIndex]
    }

    private func monthStarts(count: Int) -> [Date] {
        guard count > 0 else { return [] }
        let now = Date()
        guard let currentStart = startOfMonth(for: now) else { return [] }
        return (0..<count).reversed().compactMap { offset in
            Self.calendar.date(byAdding: .month, value: -offset, to: currentStart)
        }
    }

    private func netWorthTrendValues(for currency: String, monthStarts: [Date], currentNet: Double) -> [Double] {
        guard !monthStarts.isEmpty else { return [currentNet, currentNet] }
        let allowedMonths = Set(monthStarts)

        var flowByMonth: [Date: Double] = [:]
        for entry in appState.ledgerEntries {
            let entryCurrency = entry.currency ?? appState.currencyPreferences.baseCurrency
            guard
                entryCurrency == currency,
                let entryDate = InsightAnalytics.parsedDate(from: entry.dateLabel),
                let monthStart = startOfMonth(for: entryDate),
                allowedMonths.contains(monthStart)
            else {
                continue
            }

            let delta: Double
            switch (entry.kind ?? "").uppercased() {
            case "INCOME":
                delta = abs(entry.amount)
            case "EXPENSE", "INVESTMENT":
                delta = -abs(entry.amount)
            default:
                delta = 0
            }

            guard delta != 0 else { continue }
            flowByMonth[monthStart, default: 0] += delta
        }

        var values = Array(repeating: currentNet, count: monthStarts.count)
        values[monthStarts.count - 1] = currentNet

        if monthStarts.count > 1 {
            for index in stride(from: monthStarts.count - 2, through: 0, by: -1) {
                let nextMonth = monthStarts[index + 1]
                let delta = flowByMonth[nextMonth] ?? 0
                values[index] = values[index + 1] - delta
            }
        }
        return values
    }

    private func startOfMonth(for date: Date) -> Date? {
        Self.calendar.date(from: Self.calendar.dateComponents([.year, .month], from: date))
    }

    private func formatAmount(_ value: Double, currencyCode: String? = nil) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode ?? appState.currencyPreferences.baseCurrency
        return formatter.string(from: NSNumber(value: value)) ?? "$0"
    }

    private func signedAmount(_ value: Double, currencyCode: String? = nil) -> String {
        let formatted = formatAmount(abs(value), currencyCode: currencyCode)
        return value < 0 ? "-\(formatted)" : "+\(formatted)"
    }

    private static let calendar = Calendar(identifier: .gregorian)
}

private struct NetWorthTile: Identifiable {
    let currency: String
    let cash: Double
    let due: Double
    let net: Double
    let trendValues: [Double]

    var id: String { currency }

    var monthOverMonthDelta: Double {
        guard trendValues.count > 1 else { return 0 }
        return trendValues[trendValues.count - 1] - trendValues[trendValues.count - 2]
    }

    var monthOverMonthPercent: Double {
        guard trendValues.count > 1 else { return 0 }
        let previous = trendValues[trendValues.count - 2]
        guard previous != 0 else { return 0 }
        return (monthOverMonthDelta / abs(previous)) * 100
    }
}

private struct NetWorthSparklineChart: View {
    private struct Point: Identifiable {
        let index: Int
        let value: Double
        var id: Int { index }
    }

    let values: [Double]

    private var points: [Point] {
        let normalized: [Double]
        if values.isEmpty {
            normalized = [0, 0]
        } else if values.count == 1 {
            normalized = [values[0], values[0]]
        } else {
            normalized = values
        }
        return normalized.enumerated().map { Point(index: $0.offset, value: $0.element) }
    }

    var body: some View {
        Chart(points) { point in
            AreaMark(
                x: .value("Month", point.index),
                y: .value("Net worth", point.value)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(
                LinearGradient(
                    colors: [LGColor.accent.opacity(0.30), LGColor.accent.opacity(0.02)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            LineMark(
                x: .value("Month", point.index),
                y: .value("Net worth", point.value)
            )
            .interpolationMethod(.catmullRom)
            .lineStyle(.init(lineWidth: 2))
            .foregroundStyle(LGColor.success.opacity(0.95))
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
        .chartPlotStyle { plot in
            plot
                .background(.clear)
        }
    }
}

private struct ValueLine: View {
    let label: String
    let value: String
    var emphasized = false

    var body: some View {
        HStack {
            Text(label)
                .font(LGTypography.meta)
                .foregroundStyle(LGColor.textSecondary)
            Spacer()
            Text(value)
                .font(emphasized ? LGTypography.amountCompact : LGTypography.meta)
                .foregroundStyle(LGColor.textPrimary)
                .monospacedDigit()
        }
    }
}
