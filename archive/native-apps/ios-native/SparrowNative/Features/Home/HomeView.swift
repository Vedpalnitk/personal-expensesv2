import Charts
import SwiftUI

private let homeExpenseGroupOrder = ["Home", "Everyday", "Transport", "Health", "Lifestyle", "Financial", "Other"]

struct HomeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedNetWorthCurrency: String?
    @State private var selectedComparisonRange: HomeComparisonRange = .sixMonths
    @State private var selectedTrendRange: HomeTrendRange = .sixMonths
    @State private var selectedCashflowMonthKey: String?
    @State private var selectedInvestmentMixMonthKey: String?
    @State private var selectedInvestmentMixScope: HomeInvestmentMixScope = .all

    private var summaryCurrencies: [String] {
        var ordered: [String] = []
        let primary = appState.currencyPreferences.baseCurrency.trimmingCharacters(in: .whitespacesAndNewlines)
        let secondary = (appState.currencyPreferences.displayCurrency ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let available = appState.availableCurrencies.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

        if !primary.isEmpty {
            ordered.append(primary)
        }
        if !secondary.isEmpty, secondary.caseInsensitiveCompare(primary) != .orderedSame {
            ordered.append(secondary)
        }

        // Home should always surface the USD/INR dashboard pair when one side is already active.
        let counterpart: String?
        if primary.caseInsensitiveCompare("USD") == .orderedSame {
            counterpart = "INR"
        } else if primary.caseInsensitiveCompare("INR") == .orderedSame {
            counterpart = "USD"
        } else {
            counterpart = nil
        }

        if let counterpart,
           available.contains(where: { $0.caseInsensitiveCompare(counterpart) == .orderedSame }),
           !ordered.contains(where: { $0.caseInsensitiveCompare(counterpart) == .orderedSame }) {
            ordered.append(counterpart)
        }

        for code in available where !code.isEmpty {
            guard !ordered.contains(where: { $0.caseInsensitiveCompare(code) == .orderedSame }) else { continue }
            ordered.append(code)
            if ordered.count >= 2 {
                break
            }
        }

        if ordered.isEmpty {
            ordered = Array(Set(appState.accounts.map(\.currency))).sorted()
        }

        return ordered.isEmpty ? ["USD"] : Array(ordered.prefix(2))
    }

    private var netWorthCards: [HomeNetWorthCard] {
        let balances = Dictionary(grouping: appState.accounts, by: \.currency).mapValues { accounts in
            accounts.reduce((positive: 0.0, negative: 0.0)) { partial, account in
                let available = account.balance.available
                if available >= 0 {
                    return (positive: partial.positive + available, negative: partial.negative)
                }
                return (positive: partial.positive, negative: partial.negative + abs(available))
            }
        }

        return summaryCurrencies.map { currency in
            let totals = balances[currency] ?? (positive: 0.0, negative: 0.0)
            let net = totals.positive - totals.negative
            let trend = buildNetWorthTrend(for: currency, currentNet: net)
            let previous = trend.count > 1 ? trend[trend.count - 2].value : net
            let change = net - previous
            let changePct = previous == 0 ? 0 : (change / abs(previous)) * 100

            return HomeNetWorthCard(
                currency: currency,
                cash: totals.positive,
                due: totals.negative,
                net: net,
                change: change,
                changePct: changePct,
                trend: trend
            )
        }
    }

    private var activeNetWorthCurrency: String {
        if let selectedNetWorthCurrency,
           summaryCurrencies.contains(where: { $0.localizedCaseInsensitiveCompare(selectedNetWorthCurrency) == .orderedSame }) {
            return selectedNetWorthCurrency
        }
        return summaryCurrencies.first ?? "USD"
    }

    private var activeNetWorthCard: HomeNetWorthCard? {
        netWorthCards.first(where: { $0.currency.localizedCaseInsensitiveCompare(activeNetWorthCurrency) == .orderedSame })
            ?? netWorthCards.first
    }

    private var attentionItems: [HomeAttentionItem] {
        var items: [HomeAttentionItem] = []
        let primaryCurrency = appState.currencyPreferences.baseCurrency

        if !appState.settingsSetup.currencyConfirmed {
            items.append(
                HomeAttentionItem(
                    title: "Currency confirmation pending",
                    detail: "Confirm workspace currencies so dashboard totals stay aligned.",
                    tone: .warning,
                    destination: .settings,
                    badge: "SETTINGS",
                    icon: "exclamationmark.triangle.fill"
                )
            )
        }

        if appState.accounts.isEmpty {
            items.append(
                HomeAttentionItem(
                    title: "No accounts added yet",
                    detail: "Add at least one account before tracking balances and cashflow.",
                    tone: .info,
                    destination: .settings,
                    badge: "SETUP",
                    icon: "building.columns.fill"
                )
            )
        }

        let monthToken = Self.monthToken(for: Date())
        let expenseRows = appState.ledgerEntries.filter { entry in
            guard (entry.kind ?? "").uppercased() == "EXPENSE" else { return false }
            let currency = entry.currency ?? primaryCurrency
            guard currency == primaryCurrency else { return false }
            guard let date = InsightAnalytics.parsedDate(from: entry.dateLabel) else { return false }
            return Self.monthToken(for: date) == monthToken
        }
        let spentByGroup = Dictionary(grouping: expenseRows, by: { resolveExpenseGroupName(for: $0.category) })
            .mapValues { rows in rows.reduce(0.0) { $0 + abs($1.amount) } }

        let budgetRows = appState.budgets.filter { $0.currency == primaryCurrency && $0.month == monthToken }
        let budgetByGroup = Dictionary(budgetRows.map { ($0.group, $0.amount) }, uniquingKeysWith: { _, latest in latest })
        let totalBudget = budgetByGroup.values.reduce(0.0, +)
        let totalSpent = spentByGroup.values.reduce(0.0, +)

        if totalBudget > 0, totalSpent > totalBudget {
            items.append(
                HomeAttentionItem(
                    title: "Budget exceeded this month",
                    detail: "You are \(formatCurrency(totalSpent - totalBudget, currency: primaryCurrency, maximumFractionDigits: 0)) over your monthly budget.",
                    tone: .danger,
                    destination: .plan,
                    badge: "PLAN",
                    icon: "chart.bar.xaxis"
                )
            )
        } else if totalBudget > 0, totalSpent / max(totalBudget, 1) >= 0.85 {
            items.append(
                HomeAttentionItem(
                    title: "Budget running tight",
                    detail: "Only \(formatCurrency(max(totalBudget - totalSpent, 0), currency: primaryCurrency, maximumFractionDigits: 0)) remains for this month.",
                    tone: .warning,
                    destination: .plan,
                    badge: "PLAN",
                    icon: "gauge.with.dots.needle.67percent"
                )
            )
        }

        if let goal = nextPriorityGoal {
            let dateLabel = goal.targetDate.map(Self.shortDate) ?? "No due date"
            items.append(
                HomeAttentionItem(
                    title: "Goal due soon",
                    detail: "\(goal.name) needs \(formatCurrency(goal.remaining, currency: goal.currency ?? primaryCurrency, maximumFractionDigits: 0)) more by \(dateLabel).",
                    tone: .info,
                    destination: .plan,
                    badge: "GOAL",
                    icon: "target"
                )
            )
        }

        return Array(items.prefix(3))
    }

    private var nextPriorityGoal: GoalRecord? {
        let now = Date()
        let soonCutoff = Calendar.current.date(byAdding: .day, value: 45, to: now) ?? now

        return appState.goals
            .filter { goal in
                goal.status.uppercased() != "ACHIEVED"
                    && goal.remaining > 0
                    && goal.priority == 1
                    && {
                        guard let targetDate = goal.targetDate else { return false }
                        guard let parsed = Self.parseISODate(targetDate) else { return false }
                        return parsed >= now && parsed <= soonCutoff
                    }()
            }
            .sorted { lhs, rhs in
                let left = Self.parseISODate(lhs.targetDate ?? "") ?? .distantFuture
                let right = Self.parseISODate(rhs.targetDate ?? "") ?? .distantFuture
                return left < right
            }
            .first
    }

    private var recentEntries: [LedgerEntry] {
        appState.ledgerEntries
            .sorted {
                let left = InsightAnalytics.parsedDate(from: $0.dateLabel) ?? .distantPast
                let right = InsightAnalytics.parsedDate(from: $1.dateLabel) ?? .distantPast
                return left > right
            }
            .prefix(3)
            .map { $0 }
    }

    private var dashboardEntries: [LedgerEntry] {
        let fallback = appState.currencyPreferences.baseCurrency
        return appState.ledgerEntries.filter { ($0.currency ?? fallback) == activeNetWorthCurrency }
    }

    private var monthlyTrendPoints: [MonthlyTrendPoint] {
        InsightAnalytics.monthlySeries(entries: dashboardEntries, months: 6)
    }

    private var comparisonTrendPoints: [MonthlyTrendPoint] {
        InsightAnalytics.monthlySeries(entries: dashboardEntries, months: selectedComparisonRange.monthCount)
    }

    private var expenseTimelinePoints: [MonthlyTrendPoint] {
        InsightAnalytics.monthlySeries(entries: dashboardEntries, months: selectedTrendRange.monthCount)
    }

    private var dashboardMonthPoints: [MonthlyTrendPoint] {
        let points = InsightAnalytics.monthlySeries(entries: dashboardEntries, months: 12)
        let nonEmpty = points.filter { $0.income != 0 || $0.expense != 0 }
        return nonEmpty.isEmpty ? points : nonEmpty
    }

    private var activeCashflowPoint: MonthlyTrendPoint? {
        guard !dashboardMonthPoints.isEmpty else { return nil }
        if let selectedCashflowMonthKey,
           let match = dashboardMonthPoints.first(where: { Self.monthKey(for: $0.monthStart) == selectedCashflowMonthKey }) {
            return match
        }
        return dashboardMonthPoints.last
    }

    private var activeInvestmentMixPoint: MonthlyTrendPoint? {
        guard !dashboardMonthPoints.isEmpty else { return nil }
        if let selectedInvestmentMixMonthKey,
           let match = dashboardMonthPoints.first(where: { Self.monthKey(for: $0.monthStart) == selectedInvestmentMixMonthKey }) {
            return match
        }
        return dashboardMonthPoints.last
    }

    private var investmentMixMonthEntries: [LedgerEntry] {
        guard let activeInvestmentMixPoint else { return [] }
        let token = Self.monthToken(for: activeInvestmentMixPoint.monthStart)
        return dashboardEntries.filter { entry in
            guard let date = InsightAnalytics.parsedDate(from: entry.dateLabel) else { return false }
            return Self.monthToken(for: date) == token
        }
    }

    private var investmentMixSourceEntries: [LedgerEntry] {
        switch selectedInvestmentMixScope {
        case .all:
            return investmentMixMonthEntries
        case .investments:
            return investmentMixMonthEntries.filter { ($0.kind ?? "").uppercased() == "INVESTMENT" }
        case .spending:
            return investmentMixMonthEntries.filter { ($0.kind ?? "").uppercased() == "EXPENSE" }
        }
    }

    private var investmentMixPoints: [InvestmentMixPoint] {
        InsightAnalytics.investmentMix(entries: investmentMixSourceEntries)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Color.clear
                            .frame(height: 1)

                        if let dataError = appState.dataError {
                            HomeNoticeBanner(message: dataError)
                        }

                        dashboardFilterBar
                        overallNetWorthPanel
                        analyticsTilesPanel
                        quickActionsPanel

                        if !attentionItems.isEmpty {
                            attentionPanel
                        }

                        recentPulsePanel
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, minHeight: 640, alignment: .topLeading)
                }
                .scrollIndicators(.hidden)
                .refreshable {
                    await appState.refreshDashboardData()
                }
            }
            .navigationTitle("Home")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    LGToolbarAppIcon()
                }

                ToolbarItem(placement: .topBarTrailing) {
                    LGToolbarAvatar()
                }
            }
        }
    }

    private var dashboardFilterBar: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("DISPLAY")
                    .font(LGTypography.caption)
                    .tracking(3.0)
                    .foregroundStyle(LGColor.accent)
                Text("Dashboard currency")
                    .font(LGTypography.control)
                    .foregroundStyle(LGColor.textPrimary)
            }

            Spacer(minLength: 8)

            if summaryCurrencies.count > 1 {
                dashboardCurrencySwitcher
            }
        }
        .padding(.horizontal, 2)
    }

    private var analyticsTilesPanel: some View {
        VStack(spacing: 14) {
            analyticsTile(
                title: "Income vs expenses",
                subtitle: "Monthly comparison",
                variant: .cobalt
            ) {
                HomeFilterMenuPill(
                    title: selectedComparisonRange.label,
                    options: HomeComparisonRange.allCases.map { ($0.label, $0) },
                    selection: $selectedComparisonRange
                )
            } content: {
                HomeAnalyticsIncomeExpenseChart(points: comparisonTrendPoints)
                    .frame(height: 170)
            }

            analyticsTile(
                title: "Expense timeline",
                subtitle: "Totals per month",
                variant: .cobalt
            ) {
                HomeFilterMenuPill(
                    title: selectedTrendRange.label,
                    options: HomeTrendRange.allCases.map { ($0.label, $0) },
                    selection: $selectedTrendRange
                )
            } content: {
                HomeAnalyticsExpenseTimelineChart(points: expenseTimelinePoints)
                    .frame(height: 164)
            }

            analyticsTile(
                title: "Cashflow bridge",
                subtitle: activeCashflowPoint.map { "Cashflow · \(Self.monthContextFormatter.string(from: $0.monthStart))" } ?? monthContextLabel,
                variant: .aurora
            ) {
                HomeStepperPill(
                    label: activeCashflowPoint.map { Self.monthLabel(for: $0.monthStart).uppercased() } ?? "--",
                    canStepBackward: canStepCashflowMonth(by: -1),
                    canStepForward: canStepCashflowMonth(by: 1),
                    onBackward: { shiftCashflowMonth(by: -1) },
                    onForward: { shiftCashflowMonth(by: 1) }
                )
            } content: {
                HomeAnalyticsCashflowChart(points: activeCashflowPoint.map { [$0] } ?? [])
                    .frame(height: 164)
            }

            analyticsTile(
                title: "Investment mix",
                subtitle: activeInvestmentMixPoint.map { "Allocation · \(Self.monthContextFormatter.string(from: $0.monthStart))" } ?? "Allocation",
                variant: .cobalt
            ) {
                HStack(spacing: 8) {
                    HomeStepperPill(
                        label: activeInvestmentMixPoint.map { Self.monthLabel(for: $0.monthStart).uppercased() } ?? "--",
                        canStepBackward: canStepInvestmentMonth(by: -1),
                        canStepForward: canStepInvestmentMonth(by: 1),
                        onBackward: { shiftInvestmentMonth(by: -1) },
                        onForward: { shiftInvestmentMonth(by: 1) }
                    )

                    HomeFilterMenuPill(
                        title: selectedInvestmentMixScope.label,
                        options: HomeInvestmentMixScope.allCases.map { ($0.label, $0) },
                        selection: $selectedInvestmentMixScope
                    )
                }
            } content: {
                HomeAnalyticsInvestmentMixChart(points: investmentMixPoints, currency: activeNetWorthCurrency)
                    .frame(height: 176)
            }
        }
    }

    private var monthContextLabel: String {
        Self.monthContextFormatter.string(from: Date())
    }

    private func canStepCashflowMonth(by delta: Int) -> Bool {
        guard let current = activeCashflowPoint else { return false }
        let keys = dashboardMonthPoints.map { Self.monthKey(for: $0.monthStart) }
        guard let index = keys.firstIndex(of: Self.monthKey(for: current.monthStart)) else { return false }
        let nextIndex = index + delta
        return dashboardMonthPoints.indices.contains(nextIndex)
    }

    private func shiftCashflowMonth(by delta: Int) {
        guard let current = activeCashflowPoint else { return }
        let keys = dashboardMonthPoints.map { Self.monthKey(for: $0.monthStart) }
        guard let index = keys.firstIndex(of: Self.monthKey(for: current.monthStart)) else { return }
        let nextIndex = index + delta
        guard dashboardMonthPoints.indices.contains(nextIndex) else { return }
        selectedCashflowMonthKey = Self.monthKey(for: dashboardMonthPoints[nextIndex].monthStart)
    }

    private func canStepInvestmentMonth(by delta: Int) -> Bool {
        guard let current = activeInvestmentMixPoint else { return false }
        let keys = dashboardMonthPoints.map { Self.monthKey(for: $0.monthStart) }
        guard let index = keys.firstIndex(of: Self.monthKey(for: current.monthStart)) else { return false }
        let nextIndex = index + delta
        return dashboardMonthPoints.indices.contains(nextIndex)
    }

    private func shiftInvestmentMonth(by delta: Int) {
        guard let current = activeInvestmentMixPoint else { return }
        let keys = dashboardMonthPoints.map { Self.monthKey(for: $0.monthStart) }
        guard let index = keys.firstIndex(of: Self.monthKey(for: current.monthStart)) else { return }
        let nextIndex = index + delta
        guard dashboardMonthPoints.indices.contains(nextIndex) else { return }
        selectedInvestmentMixMonthKey = Self.monthKey(for: dashboardMonthPoints[nextIndex].monthStart)
    }

    private func analyticsTile<Actions: View, Content: View>(
        title: String,
        subtitle: String,
        variant: LGPanelVariant,
        @ViewBuilder actions: () -> Actions,
        @ViewBuilder content: () -> Content
    ) -> some View {
        LGPanel(variant: variant, titleWeight: .semibold) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(LGTypography.cardTitle.weight(.semibold))
                            .foregroundStyle(LGColor.textPrimary)
                            .lineLimit(2)

                        Text(subtitle)
                            .font(LGTypography.meta)
                            .foregroundStyle(.white.opacity(0.84))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    actions()
                }

                content()
            }
        }
    }

    private var overallNetWorthPanel: some View {
        LGPanel(variant: .cobalt, titleWeight: .semibold) {
            VStack(spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Overall net worth")
                            .font(LGTypography.cardTitle.weight(.semibold))
                            .foregroundStyle(LGColor.textPrimary)

                        Text("Multi-currency snapshot")
                            .font(LGTypography.meta)
                            .foregroundStyle(.white.opacity(0.88))
                    }

                    Spacer(minLength: 8)
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)

                if let activeNetWorthCard {
                    netWorthCard(activeNetWorthCard)
                }
            }
        }
    }

    private var dashboardCurrencySwitcher: some View {
        HStack(spacing: 4) {
            ForEach(Array(summaryCurrencies.prefix(2)), id: \.self) { currency in
                let isSelected = currency.localizedCaseInsensitiveCompare(activeNetWorthCurrency) == .orderedSame

                Button {
                    selectedNetWorthCurrency = currency
                } label: {
                    Text(currency.uppercased())
                        .font(LGTypography.chip)
                        .tracking(1.6)
                        .foregroundStyle(isSelected ? LGColor.textPrimary : .white.opacity(0.74))
                        .frame(minWidth: 52)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 8)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? Color.white.opacity(0.14) : Color.clear)
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .stroke(isSelected ? LGColor.accent.opacity(0.42) : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(
            Capsule(style: .continuous)
                .fill(Color.white.opacity(0.07))
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private func netWorthCard(_ card: HomeNetWorthCard) -> some View {
        let changeTone = card.change >= 0 ? HomeTone.success : HomeTone.danger

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Text(card.currency)
                    .font(LGTypography.caption)
                    .tracking(2.3)
                    .foregroundStyle(LGColor.textMuted.opacity(0.95))

                Spacer(minLength: 12)

                HomeStatusPill(
                    text: "\(card.change >= 0 ? "+" : "")\(String(format: "%.1f", card.changePct))% · MoM",
                    tone: changeTone
                )
            }

            Text(formatCurrency(card.net, currency: card.currency))
                .font(.system(size: 28, weight: .regular, design: .default))
                .monospacedDigit()
                .foregroundStyle(LGColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text("Cash \(formatCurrency(card.cash, currency: card.currency)) · Liabilities \(formatCurrency(card.due, currency: card.currency))")
                .font(LGTypography.meta)
                .foregroundStyle(.white.opacity(0.88))
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            NetWorthSparkline(points: card.trend)
                .frame(height: 88)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.07))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private var quickActionsPanel: some View {
        LGPanel(title: "Quick actions", subtitle: "Capture activity without leaving Home", variant: .aurora, titleWeight: .semibold) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    quickActionPill(title: "Expense", icon: "minus.circle.fill", tone: .sunset, action: .expense)
                    quickActionPill(title: "Income", icon: "plus.circle.fill", tone: .aurora, action: .income)
                    quickActionPill(title: "Transfer", icon: "arrow.left.arrow.right.circle.fill", tone: .graphite, action: .transfer)
                    quickActionPill(title: "Invest", icon: "chart.line.uptrend.xyaxis.circle.fill", tone: .cobalt, action: .investment)
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func quickActionPill(
        title: String,
        icon: String,
        tone: LGPanelVariant,
        action: QuickActionType
    ) -> some View {
        Button {
            appState.selectQuickAction(action)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(iconColor(for: tone))
                    .frame(width: 28, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.white.opacity(0.10))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    )

                Text(title)
                    .font(LGTypography.control.weight(.regular))
                    .foregroundStyle(LGColor.textPrimary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.07))
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
    }

    private var attentionPanel: some View {
        LGPanel(title: "Attention", subtitle: "Tap through to resolve what needs action", variant: .rose, titleWeight: .semibold) {
            VStack(spacing: 10) {
                ForEach(attentionItems) { item in
                    Button {
                        appState.selectedTab = item.destination
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: item.icon)
                                .font(.system(size: 15, weight: .regular))
                                .foregroundStyle(item.tone.foreground)
                                .frame(width: 34, height: 34)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(item.tone.background)
                                )

                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 8) {
                                    Text(item.title)
                                        .font(LGTypography.cardTitle.weight(.regular))
                                        .foregroundStyle(LGColor.textPrimary)
                                        .multilineTextAlignment(.leading)

                                    Spacer(minLength: 8)

                                    HomeStatusPill(text: item.badge, tone: item.tone)
                                }

                                Text(item.detail)
                                    .font(LGTypography.meta)
                                    .foregroundStyle(.white.opacity(0.84))
                                    .multilineTextAlignment(.leading)
                            }

                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .regular))
                                .foregroundStyle(LGColor.textMuted.opacity(0.95))
                                .padding(.top, 2)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(Color.white.opacity(0.10), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var recentPulsePanel: some View {
        LGPanel(title: "Recent pulse", subtitle: "Latest activity with a quick jump into Ledger", variant: .graphite, titleWeight: .semibold) {
            VStack(spacing: 12) {
                if recentEntries.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("No activity yet")
                            .font(LGTypography.cardTitle.weight(.regular))
                            .foregroundStyle(LGColor.textPrimary)

                        Text("Use quick actions to add your first transaction or import activity from Settings.")
                            .font(LGTypography.meta)
                            .foregroundStyle(.white.opacity(0.82))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color.white.opacity(0.06))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    )
                } else {
                    ForEach(recentEntries) { entry in
                        recentEntryRow(entry)
                    }
                }

                Button {
                    appState.selectedTab = .activity
                } label: {
                    HStack(spacing: 8) {
                        Text("Open Ledger")
                            .font(LGTypography.control.weight(.regular))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 13, weight: .regular))
                    }
                    .foregroundStyle(LGColor.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [LGColor.accent.opacity(0.82), LGColor.accentAlt.opacity(0.78)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(Color.white.opacity(0.18), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func recentEntryRow(_ entry: LedgerEntry) -> some View {
        let tone = amountTone(for: entry)
        let currency = entry.currency ?? appState.currencyPreferences.baseCurrency

        return Button {
            appState.selectedTab = .activity
        } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.description)
                        .font(LGTypography.cardTitle.weight(.regular))
                        .foregroundStyle(LGColor.textPrimary)
                        .lineLimit(1)

                    Text("\(entry.category) · \(Self.shortDate(entry.dateLabel))")
                        .font(LGTypography.meta)
                        .foregroundStyle(.white.opacity(0.82))
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 4) {
                    Text(formattedSignedAmount(for: entry, currency: currency))
                        .font(LGTypography.control.weight(.regular))
                        .monospacedDigit()
                        .foregroundStyle(tone)

                    HomeKindPill(kind: entry.kind ?? "ENTRY")
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func buildNetWorthTrend(for currency: String, currentNet: Double) -> [HomeSparklinePoint] {
        let months = Self.monthStarts(count: 6)
        let keys = months.map(Self.monthKey)
        var flowByMonth: [String: Double] = [:]

        for entry in appState.ledgerEntries where (entry.currency ?? appState.currencyPreferences.baseCurrency) == currency {
            guard let date = InsightAnalytics.parsedDate(from: entry.dateLabel) else { continue }
            let delta: Double
            switch (entry.kind ?? "").uppercased() {
            case "INCOME":
                delta = abs(entry.amount)
            case "EXPENSE", "INVESTMENT":
                delta = -abs(entry.amount)
            default:
                delta = 0
            }
            flowByMonth[Self.monthKey(for: date), default: 0] += delta
        }

        var values = Array(repeating: 0.0, count: months.count)
        guard !values.isEmpty else { return [] }

        values[values.count - 1] = currentNet
        if values.count > 1 {
            for index in stride(from: values.count - 2, through: 0, by: -1) {
                let delta = flowByMonth[keys[index + 1], default: 0]
                values[index] = values[index + 1] - delta
            }
        }

        return months.enumerated().map { index, monthStart in
            HomeSparklinePoint(
                label: Self.monthLabel(for: monthStart),
                value: values[index]
            )
        }
    }

    private func resolveExpenseGroupName(for categoryName: String) -> String {
        if let category = appState.expenseCategories.first(where: {
            $0.name.localizedCaseInsensitiveCompare(categoryName) == .orderedSame
        }) {
            return resolveExpenseGroup(for: category)
        }

        if let knownGroup = homeExpenseGroupOrder.first(where: {
            $0.localizedCaseInsensitiveCompare(categoryName) == .orderedSame
        }) {
            return knownGroup
        }

        let trimmed = categoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Other" : trimmed
    }

    private func resolveExpenseGroup(for category: MetadataCategory) -> String {
        let slug = (category.slug ?? "").lowercased()
        for group in homeExpenseGroupOrder where group != "Other" {
            let groupSlug = slugify(group)
            if slug.hasPrefix("expense-\(groupSlug)-") {
                return group
            }
        }
        return "Other"
    }

    private func slugify(_ value: String) -> String {
        value
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
    }

    private func iconColor(for variant: LGPanelVariant) -> Color {
        switch variant {
        case .aurora: return LGColor.success
        case .cobalt: return LGColor.accent
        case .sunset: return LGColor.warning
        case .rose: return LGColor.danger
        case .graphite, .midnight: return LGColor.textPrimary
        }
    }

    private func amountTone(for entry: LedgerEntry) -> Color {
        switch (entry.kind ?? "").uppercased() {
        case "INCOME":
            return LGColor.success
        case "EXPENSE", "INVESTMENT":
            return LGColor.textPrimary
        default:
            return LGColor.textPrimary
        }
    }

    private func formattedSignedAmount(for entry: LedgerEntry, currency: String) -> String {
        let signed = entry.signedAmount
        let prefix = signed > 0 ? "+" : signed < 0 ? "−" : ""
        return "\(prefix)\(formatCurrency(abs(signed), currency: currency, maximumFractionDigits: 0))"
    }

    private func formatCurrency(_ value: Double, currency: String, maximumFractionDigits: Int = 2) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        formatter.minimumFractionDigits = maximumFractionDigits == 2 ? 2 : 0
        formatter.maximumFractionDigits = maximumFractionDigits
        return formatter.string(from: NSNumber(value: value)) ?? "\(currency) \(value)"
    }

    private static func monthStarts(count: Int) -> [Date] {
        guard count > 0 else { return [] }
        let calendar = Calendar(identifier: .gregorian)
        let now = Date()
        let currentMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now

        return (0..<count).reversed().compactMap { offset in
            calendar.date(byAdding: .month, value: -offset, to: currentMonth)
        }
    }

    private static func monthLabel(for date: Date) -> String {
        monthLabelFormatter.string(from: date)
    }

    private static func monthKey(for date: Date) -> String {
        monthKeyFormatter.string(from: date)
    }

    private static func monthToken(for date: Date) -> String {
        monthTokenFormatter.string(from: date)
    }

    private static func shortDate(_ value: String) -> String {
        guard let date = parseISODate(value) else { return value }
        return shortDateFormatter.string(from: date)
    }

    private static func parseISODate(_ value: String) -> Date? {
        if let parsed = InsightAnalytics.parsedDate(from: value) {
            return parsed
        }
        return isoDayFormatter.date(from: value)
    }

    private static let monthLabelFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale.current
        formatter.dateFormat = "MMM"
        return formatter
    }()

    private static let monthKeyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-M"
        return formatter
    }()

    private static let monthTokenFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM"
        return formatter
    }()

    private static let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale.current
        formatter.dateFormat = "MMM d"
        return formatter
    }()

    private static let monthContextFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale.current
        formatter.dateFormat = "MMM yyyy"
        return formatter
    }()

    private static let isoDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}

private struct HomeNetWorthCard: Identifiable {
    let currency: String
    let cash: Double
    let due: Double
    let net: Double
    let change: Double
    let changePct: Double
    let trend: [HomeSparklinePoint]

    var id: String { currency }
}

private struct HomeSparklinePoint: Identifiable {
    let label: String
    let value: Double

    var id: String { label }
}

private struct HomeAttentionItem: Identifiable {
    let title: String
    let detail: String
    let tone: HomeTone
    let destination: RootTab
    let badge: String
    let icon: String

    var id: String { title }
}

private struct HomeAnalyticsIncomeExpenseChart: View {
    let points: [MonthlyTrendPoint]

    var body: some View {
        if points.allSatisfy({ $0.income == 0 && $0.expense == 0 }) {
            HomeCompactEmptyState(message: "No income or expense data yet.")
        } else {
            Chart(points) { point in
                AreaMark(
                    x: .value("Month", point.monthStart, unit: .month),
                    y: .value("Income", point.income)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(LGColor.success.opacity(0.14))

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
                .foregroundStyle(LGColor.danger.opacity(0.96))

                PointMark(
                    x: .value("Month", point.monthStart, unit: .month),
                    y: .value("Expense", point.expense)
                )
                .symbol(.circle)
                .symbolSize(28)
                .foregroundStyle(LGColor.danger)
            }
            .chartLegend(.hidden)
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine().foregroundStyle(.white.opacity(0.12))
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(homeShortAmount(amount))
                                .font(LGTypography.caption)
                                .foregroundStyle(.white.opacity(0.74))
                                .monospacedDigit()
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { value in
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                        .font(LGTypography.caption)
                        .foregroundStyle(.white.opacity(0.74))
                }
            }
        }
    }
}

private struct HomeAnalyticsExpenseTimelineChart: View {
    let points: [MonthlyTrendPoint]

    var body: some View {
        if points.allSatisfy({ $0.expense == 0 }) {
            HomeCompactEmptyState(message: "Expense timeline will appear here.")
        } else {
            Chart(points) { point in
                BarMark(
                    x: .value("Month", point.monthStart, unit: .month),
                    y: .value("Expense", point.expense)
                )
                .cornerRadius(6)
                .foregroundStyle(
                    LinearGradient(
                        colors: [LGColor.accent.opacity(0.94), LGColor.accentAlt.opacity(0.88)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine().foregroundStyle(.white.opacity(0.12))
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(homeShortAmount(amount))
                                .font(LGTypography.caption)
                                .foregroundStyle(.white.opacity(0.74))
                                .monospacedDigit()
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { value in
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                        .font(LGTypography.caption)
                        .foregroundStyle(.white.opacity(0.74))
                }
            }
        }
    }
}

private struct HomeAnalyticsCashflowChart: View {
    let points: [MonthlyTrendPoint]

    var body: some View {
        if points.allSatisfy({ $0.net == 0 }) {
            HomeCompactEmptyState(message: "Cashflow bridge needs monthly activity.")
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
                    AxisGridLine().foregroundStyle(.white.opacity(0.12))
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(homeSignedShortAmount(amount))
                                .font(LGTypography.caption)
                                .foregroundStyle(.white.opacity(0.74))
                                .monospacedDigit()
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { value in
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                        .font(LGTypography.caption)
                        .foregroundStyle(.white.opacity(0.74))
                }
            }
            .chartPlotStyle { plot in
                plot.background(.white.opacity(0.02))
            }
        }
    }
}

private struct HomeAnalyticsInvestmentMixChart: View {
    let points: [InvestmentMixPoint]
    let currency: String

    private let palette: [Color] = [
        LGColor.accent,
        LGColor.success,
        LGColor.accentAlt,
        LGColor.warning,
        LGColor.danger,
        Color.white.opacity(0.72)
    ]

    private var total: Double {
        points.reduce(0) { $0 + $1.value }
    }

    private var topLabel: String? {
        points.max(by: { $0.value < $1.value })?.label
    }

    var body: some View {
        if points.isEmpty {
            HomeCompactEmptyState(message: "No investment allocation data yet.")
        } else {
            VStack(alignment: .leading, spacing: 10) {
                ZStack {
                    Chart(Array(points.enumerated()), id: \.element.id) { index, point in
                        SectorMark(
                            angle: .value("Amount", point.value),
                            innerRadius: .ratio(0.60),
                            angularInset: 1.2
                        )
                        .foregroundStyle(palette[index % palette.count])
                    }
                    .chartLegend(.hidden)

                    VStack(spacing: 2) {
                        Text(homeShortAmount(total))
                            .font(LGTypography.amountCompact)
                            .foregroundStyle(LGColor.textPrimary)
                            .monospacedDigit()
                        Text(currency.uppercased())
                            .font(LGTypography.caption)
                            .tracking(1.2)
                            .foregroundStyle(.white.opacity(0.72))
                    }
                }

                if let topLabel {
                    Text("Top: \(topLabel)")
                        .font(LGTypography.meta)
                        .foregroundStyle(.white.opacity(0.82))
                        .lineLimit(1)
                }
            }
        }
    }
}

private struct HomeCompactEmptyState: View {
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Spacer(minLength: 0)
            Text(message)
                .font(LGTypography.meta)
                .foregroundStyle(.white.opacity(0.78))
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private func homeShortAmount(_ value: Double) -> String {
    let absolute = abs(value)
    switch absolute {
    case 1_000_000...:
        return String(format: "$%.1fM", value / 1_000_000)
    case 1_000...:
        return String(format: "$%.0fK", value / 1_000)
    default:
        return String(format: "$%.0f", value)
    }
}

private func homeSignedShortAmount(_ value: Double) -> String {
    let prefix: String
    if value > 0 {
        prefix = "+"
    } else if value < 0 {
        prefix = "-"
    } else {
        prefix = ""
    }
    return "\(prefix)\(homeShortAmount(abs(value)))"
}

private struct HomeFilterMenuPill<Selection: Hashable>: View {
    let title: String
    let options: [(String, Selection)]
    @Binding var selection: Selection

    var body: some View {
        Menu {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                Button {
                    selection = option.1
                } label: {
                    if selection == option.1 {
                        Label(option.0, systemImage: "checkmark")
                    } else {
                        Text(option.0)
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(title.uppercased())
                    .font(LGTypography.caption)
                    .tracking(1.6)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold, design: .default))
            }
            .foregroundStyle(.white.opacity(0.9))
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.08))
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            )
            .clipShape(Capsule(style: .continuous))
        }
    }
}

private struct HomeStepperPill: View {
    let label: String
    let canStepBackward: Bool
    let canStepForward: Bool
    let onBackward: () -> Void
    let onForward: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onBackward) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 10, weight: .semibold, design: .default))
                    .foregroundStyle(canStepBackward ? .white.opacity(0.88) : .white.opacity(0.36))
            }
            .buttonStyle(.plain)
            .disabled(!canStepBackward)

            Text(label)
                .font(LGTypography.caption)
                .tracking(1.6)
                .foregroundStyle(.white.opacity(0.9))

            Button(action: onForward) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold, design: .default))
                    .foregroundStyle(canStepForward ? .white.opacity(0.88) : .white.opacity(0.36))
            }
            .buttonStyle(.plain)
            .disabled(!canStepForward)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.08))
        .overlay(
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
        .clipShape(Capsule(style: .continuous))
    }
}

private enum HomeComparisonRange: CaseIterable {
    case sixMonths
    case twelveMonths
    case yearToDate

    var label: String {
        switch self {
        case .sixMonths: return "Last 6 months"
        case .twelveMonths: return "Last 12 months"
        case .yearToDate: return "Year to date"
        }
    }

    var monthCount: Int {
        switch self {
        case .sixMonths: return 6
        case .twelveMonths: return 12
        case .yearToDate: return max(Calendar.current.component(.month, from: Date()), 1)
        }
    }
}

private enum HomeTrendRange: CaseIterable {
    case threeMonths
    case sixMonths
    case twelveMonths

    var label: String {
        switch self {
        case .threeMonths: return "Last 3 months"
        case .sixMonths: return "Last 6 months"
        case .twelveMonths: return "Last 12 months"
        }
    }

    var monthCount: Int {
        switch self {
        case .threeMonths: return 3
        case .sixMonths: return 6
        case .twelveMonths: return 12
        }
    }
}

private enum HomeInvestmentMixScope: CaseIterable {
    case all
    case investments
    case spending

    var label: String {
        switch self {
        case .all: return "All"
        case .investments: return "Investments"
        case .spending: return "Spending"
        }
    }
}

private enum HomeTone {
    case info
    case success
    case warning
    case danger

    var foreground: Color {
        switch self {
        case .info: return LGColor.accent
        case .success: return LGColor.success
        case .warning: return LGColor.warning
        case .danger: return LGColor.danger
        }
    }

    var background: Color {
        switch self {
        case .info: return LGColor.accent.opacity(0.18)
        case .success: return LGColor.success.opacity(0.18)
        case .warning: return LGColor.warning.opacity(0.16)
        case .danger: return LGColor.danger.opacity(0.18)
        }
    }
}

private struct NetWorthSparkline: View {
    let points: [HomeSparklinePoint]

    var body: some View {
        if points.isEmpty {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.04))
        } else {
            Chart(points) { point in
                AreaMark(
                    x: .value("Month", point.label),
                    y: .value("Net worth", point.value)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [LGColor.accent.opacity(0.24), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Month", point.label),
                    y: .value("Net worth", point.value)
                )
                .interpolationMethod(.catmullRom)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                .foregroundStyle(LGColor.accent)
            }
            .chartXAxis {
                AxisMarks(values: points.map(\.label)) { value in
                    AxisGridLine().foregroundStyle(.clear)
                    AxisTick().foregroundStyle(.clear)
                    AxisValueLabel {
                        if let label = value.as(String.self) {
                            Text(label)
                                .font(LGTypography.caption)
                                .foregroundStyle(.white.opacity(0.68))
                        }
                    }
                }
            }
            .chartYAxis(.hidden)
            .chartPlotStyle { plot in
                plot
                    .background(Color.clear)
            }
        }
    }
}

private struct HomeNoticeBanner: View {
    let message: String

    var body: some View {
        Text(message)
            .font(LGTypography.meta)
            .foregroundStyle(LGColor.warning)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(LGColor.warning.opacity(0.32), lineWidth: 1)
            )
    }
}

private struct HomeStatusPill: View {
    let text: String
    let tone: HomeTone

    var body: some View {
        Text(text)
            .font(LGTypography.caption)
            .tracking(1.5)
            .foregroundStyle(tone.foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(tone.background)
            .overlay(
                Capsule(style: .continuous)
                    .stroke(tone.foreground.opacity(0.25), lineWidth: 1)
            )
            .clipShape(Capsule(style: .continuous))
    }
}

private struct HomeKindPill: View {
    let kind: String

    private var label: String {
        switch kind.uppercased() {
        case "INCOME": return "INCOME"
        case "EXPENSE": return "EXPENSE"
        case "INVESTMENT": return "INVEST"
        case "TRANSFER": return "TRANSFER"
        default: return kind.uppercased()
        }
    }

    var body: some View {
        Text(label)
            .font(LGTypography.caption)
            .tracking(1.5)
            .foregroundStyle(LGColor.textMuted.opacity(0.95))
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Color.white.opacity(0.07))
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
            .clipShape(Capsule(style: .continuous))
    }
}

#Preview("Home") {
    HomeView()
        .environment(AppState.makePreviewState())
}
