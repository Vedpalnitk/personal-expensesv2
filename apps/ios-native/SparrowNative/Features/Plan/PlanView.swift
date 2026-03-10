import Charts
import SwiftUI

private let planExpenseGroupOrder = ["Home", "Everyday", "Transport", "Health", "Lifestyle", "Financial", "Other"]
private let planBreakdownTealLabel = Color(red: 0.498, green: 0.906, blue: 1.0).opacity(0.94)
private let planBreakdownTealSecondary = Color(red: 0.498, green: 0.906, blue: 1.0).opacity(0.82)

struct PlanView: View {
    @Environment(AppState.self) private var appState

    @State private var searchText = ""
    @State private var selectedCurrency: String?
    @State private var selectedGoalStatus: GoalStatusFilter = .all
    @State private var selectedGoalType = "all"
    @State private var selectedGoalPriority: GoalPriorityFilter = .all
    @State private var isFiltersExpanded = false
    @State private var sortOption: PlanGoalSortOption = .priorityHighFirst
    @State private var isAddBudgetPresented = false
    @State private var isAddGoalPresented = false
    @State private var editingGoal: GoalRecord?
    @State private var selectedBudgetMonth = PlanDateHelper.startOfMonth(Date())
    @State private var areBudgetDetailsCollapsed = false
    @State private var budgetRowFilter: BudgetRowFilter = .all
    @State private var goalCardFilter: GoalCardFilter = .all
    @State private var selectedPlanPage = 0
    @State private var chartScope: ExpenseChartScope = .all
    @State private var selectedBudgetMetric: String?
    @State private var selectedGoalChartName: String?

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

    private var activeCurrency: String {
        if let selectedCurrency, activeCurrencies.contains(selectedCurrency) {
            return selectedCurrency
        }
        return activeCurrencies.first ?? appState.currencyPreferences.baseCurrency
    }

    private var goalsInActiveCurrency: [GoalRecord] {
        let base = appState.currencyPreferences.baseCurrency
        return appState.goals.filter { ($0.currency ?? base) == activeCurrency }
    }

    private var goalTypeOptions: [PlanFilterOption] {
        let options = Set(goalsInActiveCurrency.map(\.type))
            .sorted { goalTypeLabel($0).localizedCaseInsensitiveCompare(goalTypeLabel($1)) == .orderedAscending }
            .map { PlanFilterOption(value: $0, label: goalTypeLabel($0)) }
        return [PlanFilterOption(value: "all", label: "All")] + options
    }

    private var effectiveGoalType: String {
        goalTypeOptions.contains(where: { $0.value == selectedGoalType }) ? selectedGoalType : "all"
    }

    private var activeGoalTypeLabel: String {
        goalTypeOptions.first(where: { $0.value == effectiveGoalType })?.label ?? "All"
    }

    private var goalAppliedFilterCount: Int {
        var count = 0
        if selectedGoalStatus != .all { count += 1 }
        if effectiveGoalType != "all" { count += 1 }
        if selectedGoalPriority != .all { count += 1 }
        if goalCardFilter != .all { count += 1 }
        return count
    }

    private var budgetAppliedFilterCount: Int {
        var count = 0
        if budgetRowFilter != .all { count += 1 }
        if chartScope != .all { count += 1 }
        return count
    }

    private var activePlanFilterCount: Int {
        selectedPlanPage == 0 ? budgetAppliedFilterCount : goalAppliedFilterCount
    }

    private var activeFilterSummary: String? {
        var parts: [String] = []
        if goalCardFilter != .all {
            parts.append("View: \(goalCardFilter.label)")
        }
        if selectedGoalStatus != .all {
            parts.append("Status: \(selectedGoalStatus.label)")
        }
        if effectiveGoalType != "all" {
            parts.append("Type: \(activeGoalTypeLabel)")
        }
        if selectedGoalPriority != .all {
            parts.append("Priority: \(selectedGoalPriority.label)")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var budgetFilterSummary: String? {
        var parts: [String] = []
        if chartScope != .all {
            parts.append("Scope: \(chartScope.label)")
        }
        if budgetRowFilter != .all {
            parts.append("Rows: \(budgetRowFilter.label)")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var activePlanFilterSummary: String? {
        selectedPlanPage == 0 ? budgetFilterSummary : activeFilterSummary
    }

    private var searchPlaceholder: String {
        selectedPlanPage == 0 ? "Search categories" : "Search goals"
    }

    private var filteredGoals: [GoalRecord] {
        let term = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let filtered = goalsInActiveCurrency.filter { goal in
            guard selectedGoalStatus.matches(goal.status) else { return false }
            guard selectedGoalPriority.matches(goal.priority) else { return false }
            guard effectiveGoalType == "all" || goal.type == effectiveGoalType else { return false }

            guard !term.isEmpty else { return true }
            return goal.name.lowercased().contains(term)
                || (goal.description?.lowercased().contains(term) ?? false)
                || (goal.notes?.lowercased().contains(term) ?? false)
                || goalTypeLabel(goal.type).lowercased().contains(term)
        }

        return filtered.sorted { lhs, rhs in
            switch sortOption {
            case .priorityHighFirst:
                if lhs.priority == rhs.priority {
                    return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
                }
                return lhs.priority < rhs.priority
            case .priorityLowFirst:
                if lhs.priority == rhs.priority {
                    return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
                }
                return lhs.priority > rhs.priority
            case .progressHighFirst:
                if lhs.derivedProgress == rhs.derivedProgress {
                    return lhs.priority < rhs.priority
                }
                return lhs.derivedProgress > rhs.derivedProgress
            case .targetDateSoonest:
                let lhsDate = PlanDateHelper.parseISO(lhs.targetDate) ?? .distantFuture
                let rhsDate = PlanDateHelper.parseISO(rhs.targetDate) ?? .distantFuture
                if lhsDate == rhsDate {
                    return lhs.priority < rhs.priority
                }
                return lhsDate < rhsDate
            }
        }
    }

    private var budgetGroupOptions: [String] {
        let budgetGroups = Set(appState.budgets.map(\.group))
        let categoryGroups = Set(appState.expenseCategories.map(resolveExpenseGroup(for:)))
        let spendGroups = Set(
            expenses(for: selectedBudgetMonth).map { resolveExpenseGroupName(for: $0.category) }
        )
        let merged = budgetGroups.union(categoryGroups).union(spendGroups)
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let sorted = merged.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
        return sorted.isEmpty ? ["General"] : sorted
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()
                ScrollView {
                    VStack(spacing: 8) {
                        planHeader
                        Group {
                            if selectedPlanPage == 0 {
                                budgetVsSpendPanel
                            } else {
                                goalsPagePanels(filteredGoals)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 120)
                    }
                }
                .scrollIndicators(.hidden)
                .refreshable {
                    await appState.refreshDashboardData()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .toolbar(.hidden, for: .navigationBar)
            .task {
                if appState.ledgerEntries.isEmpty {
                    await appState.refreshDashboardData()
                }
            }
            .onChange(of: selectedCurrency) { _, _ in
                selectedGoalType = "all"
            }
            .onChange(of: selectedPlanPage) { _, _ in
                isFiltersExpanded = false
            }
            .sheet(isPresented: $isAddBudgetPresented) {
                MonthlyBudgetSheet(
                    defaultCurrency: activeCurrency,
                    currencyOptions: activeCurrencies,
                    groupOptions: budgetGroupOptions,
                    defaultMonth: selectedBudgetMonth
                )
            }
            .sheet(isPresented: $isAddGoalPresented) {
                AddGoalSheet(
                    defaultCurrency: activeCurrency,
                    currencyOptions: activeCurrencies
                )
            }
            .sheet(item: $editingGoal) { goal in
                EditGoalProgressSheet(goal: goal)
            }
        }
    }

    private var planHeader: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Plan")
                    .font(.system(size: 28, weight: .regular))
                    .foregroundStyle(LGColor.textPrimary)
                Spacer(minLength: 0)
            }

            planPageTabs
            planTopControls
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    private var planPageTabs: some View {
        HStack(spacing: 6) {
            planSectionTab(title: "Budget", index: 0)
            planSectionTab(title: "Goals", index: 1)
        }
        .lgSegmentedShell()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Plan sections")
        .accessibilityValue(selectedPlanPage == 0 ? "Budget" : "Goals")
    }

    private func planSectionTab(title: String, index: Int) -> some View {
        let isActive = index == selectedPlanPage
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedPlanPage = index
            }
        } label: {
            Text(title)
                .tracking(0.2)
                .lgSegmentedItemStyle(active: isActive, accent: planBreakdownTealLabel)
        }
        .buttonStyle(.plain)
    }

    private var planTopControls: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(LGTypography.control.weight(.semibold))
                        .foregroundStyle(LGColor.textSecondary.opacity(0.92))
                    TextField(searchPlaceholder, text: $searchText)
                        .font(LGTypography.control)
                        .foregroundStyle(LGColor.textPrimary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.ultraThinMaterial.opacity(0.35))
                .overlay(
                    Capsule()
                        .stroke(LGColor.border30, lineWidth: 1)
                        .allowsHitTesting(false)
                )
                .clipShape(Capsule())

                iconControlPill(
                    systemImage: "line.3.horizontal.decrease.circle",
                    active: isFiltersExpanded || activePlanFilterCount > 0,
                    badgeText: activePlanFilterCount > 0 ? "\(activePlanFilterCount)" : nil,
                    accessibilityLabel: "Filters"
                ) {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        isFiltersExpanded.toggle()
                    }
                }

                currencySegmentedPill()
            }

            if isFiltersExpanded {
                planFiltersPanel
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if let activePlanFilterSummary {
                HStack(spacing: 8) {
                    Text(activePlanFilterSummary)
                        .font(LGTypography.caption)
                        .foregroundStyle(LGColor.textSecondary.opacity(0.92))
                        .lineLimit(2)

                    Spacer(minLength: 0)

                    Button("Clear") {
                        if selectedPlanPage == 0 {
                            resetBudgetFilters()
                        } else {
                            resetGoalFilters()
                        }
                    }
                    .font(LGTypography.caption.weight(.semibold))
                    .foregroundStyle(LGColor.textPrimary)
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var planFiltersPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            if selectedPlanPage == 0 {
                budgetFiltersPanel
            } else {
                goalFiltersPanel
            }
        }
        .padding(12)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Budget vs Spend

    private var budgetVsSpendPanel: some View {
        let monthToken = PlanDateHelper.monthToken(selectedBudgetMonth)
        let monthEntries = expenses(for: selectedBudgetMonth)
        let budgetRows = appState.budgets.filter { $0.currency == activeCurrency && $0.month.hasPrefix(monthToken) }
        let budgetsByGroup = Dictionary(budgetRows.map { ($0.group, $0.amount) }, uniquingKeysWith: { _, last in last })
        let spentByGroup = Dictionary(
            grouping: monthEntries,
            by: { resolveExpenseGroupName(for: $0.category) }
        ).mapValues { entries in
            entries.reduce(0.0) { $0 + abs($1.amount) }
        }
        let searchTerm = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let chartGroups = Set(budgetsByGroup.keys).union(spentByGroup.keys).filter { group in
            let budget = budgetsByGroup[group] ?? 0
            let spent = spentByGroup[group] ?? 0
            guard budgetRowFilter.matches(budget: budget, spent: spent) else { return false }
            guard !searchTerm.isEmpty else { return true }
            return group.lowercased().contains(searchTerm)
        }
        .sorted { lhs, rhs in
            let lhsSpent = spentByGroup[lhs] ?? 0
            let rhsSpent = spentByGroup[rhs] ?? 0
            if lhsSpent == rhsSpent {
                return lhs.localizedCaseInsensitiveCompare(rhs) == .orderedAscending
            }
            return lhsSpent > rhsSpent
        }
        let totalBudget = budgetsByGroup.values.reduce(0.0, +)
        let totalSpent = spentByGroup.values.reduce(0.0, +)
        let remaining = totalBudget - totalSpent

        return VStack(spacing: 14) {
            budgetOverviewPanel(
                totalSpent: totalSpent,
                totalBudget: totalBudget,
                remaining: remaining
            )
            budgetBreakdownPanel(
                chartGroups: chartGroups,
                budgetsByGroup: budgetsByGroup,
                spentByGroup: spentByGroup
            )
        }
    }

    private func budgetOverviewPanel(totalSpent: Double, totalBudget: Double, remaining: Double) -> some View {
        LGPanel(title: "Budgeting", subtitle: "Monthly snapshot", variant: .cobalt, titleWeight: .semibold) {
            HStack(spacing: 8) {
                monthStepperPill
                Spacer(minLength: 0)
                Button {
                    isAddBudgetPresented = true
                } label: {
                    Image(systemName: "plus")
                        .font(LGTypography.control.weight(.semibold))
                        .foregroundStyle(LGColor.textPrimary.opacity(0.95))
                        .frame(width: 34, height: 34)
                        .background(LGColor.surface10)
                        .overlay(
                            Capsule()
                                .stroke(LGColor.border20, lineWidth: 1)
                        )
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Edit monthly budgets")
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("BUDGET CASHFLOW")
                            .font(LGTypography.caption)
                            .tracking(2.0)
                            .foregroundStyle(LGColor.textSecondary.opacity(0.95))
                        Text(formatCurrency(totalSpent))
                            .font(LGTypography.amount)
                            .monospacedDigit()
                            .foregroundStyle(LGColor.textPrimary)
                        Text(totalBudget > 0
                             ? "of \(formatCurrency(totalBudget)) budget · \(Int(((totalSpent / max(totalBudget, 1)) * 100).rounded()))% used"
                             : "Set budgets to track monthly cashflow")
                            .font(LGTypography.meta)
                            .foregroundStyle(LGColor.textSecondary.opacity(0.95))
                    }
                    Spacer()
                    if totalBudget > 0 {
                        Text("\(remaining >= 0 ? "Remaining" : "Over") \(formatCurrency(abs(remaining)))")
                            .font(LGTypography.control)
                            .foregroundStyle(remaining >= 0 ? PlanColors.cyan : PlanColors.roseLight)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(LGColor.surface15)
                            .clipShape(Capsule())
                    }
                }

                budgetSummaryChart(spent: totalSpent, budget: totalBudget)
            }
            .padding(10)
            .background(LGColor.surface05)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(LGColor.border10, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private func budgetBreakdownPanel(
        chartGroups: [String],
        budgetsByGroup: [String: Double],
        spentByGroup: [String: Double]
    ) -> some View {
        LGPanel(variant: .midnight) {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("EXPENSE BREAKDOWN")
                        .font(LGTypography.caption.weight(.semibold))
                        .tracking(2.2)
                        .foregroundStyle(planBreakdownTealLabel)
                    Text("Expense category breakdown")
                        .font(LGTypography.cardTitle.weight(.semibold))
                        .foregroundStyle(LGColor.textPrimary)
                    Text("Budget vs spend by group")
                        .font(LGTypography.control)
                        .foregroundStyle(planBreakdownTealSecondary)
                }

                if areBudgetDetailsCollapsed {
                    emptyState(text: "Category rows hidden. Tap expand to view details.")
                } else if chartGroups.isEmpty {
                    emptyState(text: "No budget rows for this month")
                } else {
                    VStack(spacing: 8) {
                        ForEach(chartGroups, id: \.self) { group in
                            expenseBreakdownCard(
                                group: group,
                                budget: budgetsByGroup[group] ?? 0,
                                spent: spentByGroup[group] ?? 0
                            )
                        }
                    }
                }
            }
        }
    }

    private func budgetSummaryChart(spent: Double, budget: Double) -> some View {
        let points = [
            BudgetChartPoint(label: "Spent", value: spent, color: PlanColors.rose),
            BudgetChartPoint(label: "Budget", value: budget, color: PlanColors.cyan)
        ]
        let maxValue = max(points.map(\.value).max() ?? 1, 1)
        func barGradient(for point: BudgetChartPoint) -> LinearGradient {
            if point.label == "Spent" {
                return LinearGradient(
                    colors: [PlanColors.rose.opacity(0.95), PlanColors.roseDark.opacity(0.92)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            return LinearGradient(
                colors: [PlanColors.cyan.opacity(0.97), PlanColors.emerald.opacity(0.86)],
                startPoint: .top,
                endPoint: .bottom
            )
        }

        return Chart(points) { point in
            BarMark(
                x: .value("Metric", point.label),
                y: .value("Amount", point.value)
            )
            .foregroundStyle(barGradient(for: point))
            .cornerRadius(6)

            if let selectedBudgetMetric, selectedBudgetMetric == point.label {
                RuleMark(x: .value("Metric", point.label))
                    .foregroundStyle(LGColor.textPrimary.opacity(0.55))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                    .annotation(position: .top) {
                        Text("\(point.label) \(formatCurrency(point.value))")
                            .font(LGTypography.caption)
                            .foregroundStyle(LGColor.textPrimary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(LGColor.surface20)
                            .clipShape(Capsule())
                    }
            }
        }
        .chartXSelection(value: $selectedBudgetMetric)
        .chartYScale(domain: 0...maxValue * 1.15)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6, dash: [3, 4]))
                    .foregroundStyle(LGColor.border10.opacity(0.6))
                AxisTick()
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(formatCurrency(amount))
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: points.map(\.label)) { value in
                AxisValueLabel {
                    if let label = value.as(String.self) {
                        Text(label)
                    }
                }
            }
        }
        .frame(height: 142)
    }

    private func goalsProgressChart(_ goals: [GoalRecord]) -> some View {
        let points = goals.prefix(8).map {
            GoalProgressPoint(
                name: $0.name,
                progressPercent: max(0, min($0.derivedProgress, 1)) * 100
            )
        }

        let selectedPoint = points.first { $0.name == selectedGoalChartName }

        return VStack(alignment: .leading, spacing: 6) {
            Chart(points) { point in
                BarMark(
                    x: .value("Goal", point.name),
                    y: .value("Progress", point.progressPercent)
                )
                .foregroundStyle(PlanColors.emerald.opacity(0.86))
                .cornerRadius(5)

                if let selectedGoalChartName, selectedGoalChartName == point.name {
                    RuleMark(x: .value("Goal", point.name))
                        .foregroundStyle(LGColor.textPrimary.opacity(0.55))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                }
            }
            .chartXSelection(value: $selectedGoalChartName)
            .chartYScale(domain: 0...100)
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(position: .leading, values: [0, 50, 100]) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6, dash: [3, 4]))
                        .foregroundStyle(LGColor.border10.opacity(0.6))
                    AxisTick()
                    AxisValueLabel()
                }
            }
            .frame(height: 134)

            if let selectedPoint {
                Text("\(selectedPoint.name) · \(Int(selectedPoint.progressPercent.rounded()))%")
                    .font(LGTypography.caption)
                    .foregroundStyle(LGColor.textPrimary.opacity(0.94))
                    .lineLimit(1)
            } else {
                Text("Tap a bar to inspect goal progress")
                    .font(LGTypography.caption)
                    .foregroundStyle(LGColor.textSecondary.opacity(0.9))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var monthStepperPill: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    selectedBudgetMonth = PlanDateHelper.shiftMonth(selectedBudgetMonth, by: -1)
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(LGTypography.control.weight(.semibold))
                    .foregroundStyle(LGColor.textPrimary.opacity(0.9))
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)

            Text(PlanDateHelper.monthLabel(selectedBudgetMonth))
                .font(LGTypography.control.weight(.regular))
                .foregroundStyle(LGColor.textPrimary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .frame(minWidth: 78, alignment: .center)

            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    selectedBudgetMonth = PlanDateHelper.shiftMonth(selectedBudgetMonth, by: 1)
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(LGTypography.control.weight(.semibold))
                    .foregroundStyle(LGColor.textPrimary.opacity(0.9))
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial.opacity(0.35))
        .overlay(
            Capsule()
                .stroke(LGColor.border30, lineWidth: 1)
        )
        .clipShape(Capsule())
        .fixedSize(horizontal: true, vertical: false)
    }

    private func expenseBreakdownCard(group: String, budget: Double, spent: Double) -> some View {
        let maxValue = max(budget, spent, 1)
        let budgetWidth = budget / maxValue
        let spentWidth = spent / maxValue

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text(group)
                    .font(LGTypography.control.weight(.semibold))
                    .foregroundStyle(LGColor.textPrimary.opacity(0.96))
                    .lineLimit(1)
                Text("EXPENSE")
                    .font(LGTypography.caption.weight(.semibold))
                    .tracking(1.8)
                    .foregroundStyle(PlanColors.roseLight.opacity(0.95))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(PlanColors.rose.opacity(0.20))
                    .overlay(
                        Capsule()
                            .stroke(PlanColors.rose.opacity(0.45), lineWidth: 0.8)
                    )
                    .clipShape(Capsule())
                Spacer(minLength: 0)
                Text("\(formatCurrency(spent)) spent")
                    .font(LGTypography.caption)
                    .foregroundStyle(planBreakdownTealSecondary)
            }

            expenseBarLine(label: "Budget", value: budget, ratio: budgetWidth, color: PlanColors.cyan)
            expenseBarLine(label: "Spent", value: spent, ratio: spentWidth, color: PlanColors.rose)
        }
        .padding(10)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func expenseBarLine(label: String, value: Double, ratio: Double, color: Color) -> some View {
        HStack(spacing: 8) {
            Text(label.uppercased())
                .font(LGTypography.caption.weight(.semibold))
                .tracking(1.8)
                .foregroundStyle(planBreakdownTealLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.9)
                .fixedSize(horizontal: true, vertical: false)
                .frame(width: 64, alignment: .leading)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 5)
                    Capsule()
                        .fill(color.opacity(0.85))
                        .frame(width: max(8, proxy.size.width * max(0, min(ratio, 1))), height: 5)
                }
            }
            .frame(height: 5)
            .frame(maxWidth: 120, alignment: .leading)

            Text(formatCurrency(value))
                .font(LGTypography.control.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(LGColor.textPrimary.opacity(0.95))
                .frame(minWidth: 74, alignment: .trailing)
        }
    }

    private func resolveExpenseGroupName(for categoryName: String) -> String {
        if let category = appState.expenseCategories.first(where: {
            $0.name.localizedCaseInsensitiveCompare(categoryName) == .orderedSame
        }) {
            return resolveExpenseGroup(for: category)
        }

        if let knownGroup = planExpenseGroupOrder.first(where: {
            $0.localizedCaseInsensitiveCompare(categoryName) == .orderedSame
        }) {
            return knownGroup
        }

        let trimmed = categoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Other" : trimmed
    }

    private func resolveExpenseGroup(for category: MetadataCategory) -> String {
        let slug = (category.slug ?? "").lowercased()
        for group in planExpenseGroupOrder where group != "Other" {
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

    private func budgetMetric(label: String, value: String, tone: PlanTone) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased())
                .font(LGTypography.caption)
                .tracking(0.9)
                .foregroundStyle(LGColor.textPrimary.opacity(0.95))
            Text(value)
                .font(LGTypography.amountCompact)
                .monospacedDigit()
                .foregroundStyle(tone.textColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func budgetHealthStatus(spent: Double, budget: Double, projected: Double?) -> BudgetHealthStatus {
        if budget <= 0 {
            return BudgetHealthStatus(
                title: "No budget",
                detail: "Add monthly budgets to track overspend risk.",
                isOver: false,
                fill: LGColor.surface15,
                border: LGColor.border20,
                text: LGColor.textPrimary.opacity(0.95)
            )
        }

        let forecast = projected ?? spent
        if spent > budget {
            return BudgetHealthStatus(
                title: "Over",
                detail: "Already \(formatCurrency(spent - budget)) above budget.",
                isOver: true,
                fill: PlanColors.rose.opacity(0.24),
                border: PlanColors.rose.opacity(0.64),
                text: PlanColors.roseLight
            )
        }

        if forecast > budget {
            return BudgetHealthStatus(
                title: "At risk",
                detail: "Forecast suggests \(formatCurrency(forecast - budget)) overspend.",
                isOver: true,
                fill: PlanColors.amber.opacity(0.24),
                border: PlanColors.amber.opacity(0.58),
                text: PlanColors.amberLight
            )
        }

        let usedRatio = spent / budget
        if usedRatio >= 0.8 {
            return BudgetHealthStatus(
                title: "Near limit",
                detail: "You have \(formatCurrency(budget - spent)) left this month.",
                isOver: false,
                fill: PlanColors.amber.opacity(0.18),
                border: PlanColors.amber.opacity(0.45),
                text: PlanColors.amberLight
            )
        }

            return BudgetHealthStatus(
                title: "On track",
                detail: "Spending is within plan for this month.",
                isOver: false,
                fill: PlanColors.emerald.opacity(0.22),
            border: PlanColors.emerald.opacity(0.55),
            text: PlanColors.emeraldLight
        )
    }

    private func projectedMonthSpend(spent: Double, for month: Date) -> Double? {
        let calendar = Calendar.current
        let monthStart = PlanDateHelper.startOfMonth(month)
        guard let totalDays = calendar.range(of: .day, in: .month, for: monthStart)?.count else {
            return nil
        }

        let currentMonthStart = PlanDateHelper.startOfMonth(Date())
        if monthStart < currentMonthStart {
            return spent
        }
        if monthStart > currentMonthStart {
            return nil
        }

        let elapsedDays = max(1, calendar.component(.day, from: Date()))
        let dailyBurn = spent / Double(elapsedDays)
        return dailyBurn * Double(totalDays)
    }

    // MARK: - Goals

    private func goalsPagePanels(_ goals: [GoalRecord]) -> some View {
        VStack(spacing: 14) {
            goalsOverviewPanel(goals)
            goalsListPanel(goals)
        }
    }

    private func goalsOverviewPanel(_ goals: [GoalRecord]) -> some View {
        let visibleGoals = goals.filter { goalCardFilter.matches($0) }
        let totalTarget = visibleGoals.reduce(0.0) { $0 + $1.targetAmount }
        let totalCurrent = visibleGoals.reduce(0.0) { $0 + $1.currentAmount }
        let averageProgress = visibleGoals.isEmpty ? 0.0 : visibleGoals.reduce(0.0) { $0 + $1.derivedProgress } / Double(visibleGoals.count)
        let notStartedCount = visibleGoals.filter { $0.status.uppercased() == "NOT_STARTED" }.count
        let inProgressCount = visibleGoals.filter { $0.status.uppercased() == "IN_PROGRESS" }.count
        let achievedCount = visibleGoals.filter { $0.status.uppercased() == "ACHIEVED" }.count

        return LGPanel(variant: .cobalt) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Goals overview")
                        .font(LGTypography.cardTitle.weight(.semibold))
                        .foregroundStyle(LGColor.textPrimary)
                    Text("Funding, progress, pipeline")
                        .font(LGTypography.caption)
                        .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                        .lineLimit(1)
                        .minimumScaleFactor(0.9)
                }

                Spacer(minLength: 0)
            }

            ViewThatFits {
                HStack(alignment: .top, spacing: 10) {
                    goalOverviewMetricCard(
                        title: "Overall funding",
                        primary: formatCurrency(totalCurrent),
                        secondary: "Target \(formatCurrency(totalTarget))",
                        progress: totalTarget > 0 ? min(totalCurrent / totalTarget, 1) : 0
                    )
                    goalOverviewMetricCard(
                        title: "Average progress",
                        primary: "\(Int((averageProgress * 100).rounded()))%",
                        secondary: "\(achievedCount) achieved · \(inProgressCount) active",
                        progress: averageProgress
                    )
                    goalPipelineCard(
                        upcoming: notStartedCount,
                        active: inProgressCount,
                        achieved: achievedCount
                    )
                }

                VStack(spacing: 10) {
                    goalOverviewMetricCard(
                        title: "Overall funding",
                        primary: formatCurrency(totalCurrent),
                        secondary: "Target \(formatCurrency(totalTarget))",
                        progress: totalTarget > 0 ? min(totalCurrent / totalTarget, 1) : 0
                    )
                    goalOverviewMetricCard(
                        title: "Average progress",
                        primary: "\(Int((averageProgress * 100).rounded()))%",
                        secondary: "\(achievedCount) achieved · \(inProgressCount) active",
                        progress: averageProgress
                    )
                    goalPipelineCard(
                        upcoming: notStartedCount,
                        active: inProgressCount,
                        achieved: achievedCount
                    )
                }
            }

            if !visibleGoals.isEmpty {
                goalsProgressChart(visibleGoals)
            }
        }
    }

    private func goalsListPanel(_ goals: [GoalRecord]) -> some View {
        let visibleGoals = goals.filter { goalCardFilter.matches($0) }

        return LGPanel(variant: .midnight) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Goals")
                        .font(LGTypography.cardTitle.weight(.semibold))
                        .foregroundStyle(LGColor.textPrimary)
                    Text("Active goals and milestones")
                        .font(LGTypography.caption)
                        .foregroundStyle(LGColor.textSecondary.opacity(0.9))
                        .lineLimit(1)
                        .minimumScaleFactor(0.9)
                }

                Spacer(minLength: 0)

                Button {
                    isAddGoalPresented = true
                } label: {
                    Text("ADD GOAL")
                        .font(LGTypography.caption.weight(.regular))
                        .tracking(2.0)
                        .foregroundStyle(LGColor.textPrimary.opacity(0.95))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(LGColor.surface10)
                        .overlay(
                            Capsule()
                                .stroke(LGColor.border20, lineWidth: 1)
                        )
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add goal")
            }

            if goalsInActiveCurrency.isEmpty {
                emptyState(text: "No \(activeCurrency) goals yet")
            } else if visibleGoals.isEmpty {
                emptyState(text: "No goals match this filter")
            } else {
                ForEach(visibleGoals) { goal in
                    goalCard(goal) {
                        editingGoal = goal
                    }
                }
            }
        }
    }

    private func goalOverviewMetricCard(
        title: String,
        primary: String,
        secondary: String,
        progress: Double
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(LGTypography.caption)
                .tracking(0.9)
                .foregroundStyle(LGColor.textPrimary.opacity(0.94))
            Text(primary)
                .font(LGTypography.amount)
                .monospacedDigit()
                .foregroundStyle(LGColor.textPrimary.opacity(0.98))
            Text(secondary)
                .font(LGTypography.meta)
                .foregroundStyle(LGColor.textPrimary.opacity(0.9))
                .lineLimit(1)

            Capsule()
                .fill(Color.white.opacity(0.12))
                .frame(height: 7)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [PlanColors.cyan, PlanColors.emerald],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .mask(
                            GeometryReader { proxy in
                                Rectangle()
                                    .frame(width: max(8, proxy.size.width * max(0, min(progress, 1))))
                                    .frame(maxHeight: .infinity, alignment: .leading)
                            }
                        )
                }
                .padding(.top, 6)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func goalPipelineCard(upcoming: Int, active: Int, achieved: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("PIPELINE")
                .font(LGTypography.caption)
                .tracking(0.9)
                .foregroundStyle(LGColor.textPrimary.opacity(0.94))
            HStack(spacing: 8) {
                goalPipelineColumn(title: "Upcoming", count: upcoming)
                goalPipelineColumn(title: "Active", count: active)
                goalPipelineColumn(title: "Achieved", count: achieved)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func goalPipelineColumn(title: String, count: Int) -> some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(LGTypography.amount)
                .monospacedDigit()
                .foregroundStyle(LGColor.textPrimary.opacity(0.96))
            Text(title.uppercased())
                .font(LGTypography.caption)
                .tracking(0.8)
                .foregroundStyle(LGColor.textPrimary.opacity(0.92))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .padding(.horizontal, 6)
        .background(LGColor.surface05.opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func goalCard(
        _ goal: GoalRecord,
        onOpen: @escaping () -> Void
    ) -> some View {
        let dueLabel = goal.targetDate.map { "Due \(PlanDateHelper.shortDate($0))" } ?? "No due date"
        let metaLine = "\(goalTypeLabel(goal.type)) · \(priorityLabel(goal.priority)) · \(dueLabel)"

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(goal.name)
                        .font(LGTypography.body)
                        .foregroundStyle(LGColor.textPrimary)
                        .lineLimit(1)

                    Text(metaLine)
                        .font(LGTypography.meta)
                        .foregroundStyle(LGColor.textPrimary.opacity(0.94))
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 6) {
                    Text("\(formatCurrency(goal.currentAmount)) / \(formatCurrency(goal.targetAmount))")
                        .font(LGTypography.amountCompact)
                        .monospacedDigit()
                        .foregroundStyle(LGColor.textPrimary.opacity(0.95))

                    Image(systemName: "chevron.right")
                        .font(LGTypography.caption.weight(.semibold))
                        .foregroundStyle(LGColor.textPrimary.opacity(0.8))
                        .frame(width: 22, height: 22)
                }
            }

            fundingBar(current: goal.currentAmount, target: goal.targetAmount)

            HStack(spacing: 8) {
                Text("Remaining \(formatCurrency(goal.remaining))")
                    .font(LGTypography.amountCompact)
                    .monospacedDigit()
                    .foregroundStyle(goal.remaining <= 0 ? PlanColors.emeraldLight : LGColor.textPrimary.opacity(0.95))
                Spacer()
                statusBadge(goal.status)
            }
        }
        .padding(12)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture(perform: onOpen)
    }

    private func goalFundingHealthBand(current: Double, target: Double, projected: Double?) -> some View {
        let status = goalFundingStatus(current: current, target: target, projected: projected)
        let safeMax = max(target, current, projected ?? 0, 1)
        let fundedRatio = min(current / safeMax, 1)
        let targetRatio = target > 0 ? min(target / safeMax, 1) : nil
        let forecastRatio = projected.map { min($0 / safeMax, 1) }

        let fillGradient: LinearGradient = {
            switch status.tone {
            case .critical:
                return LinearGradient(colors: [PlanColors.rose, PlanColors.roseDark], startPoint: .leading, endPoint: .trailing)
            case .warning:
                return LinearGradient(colors: [PlanColors.amber, PlanColors.rose], startPoint: .leading, endPoint: .trailing)
            case .positive:
                return LinearGradient(colors: [PlanColors.emerald, PlanColors.cyan], startPoint: .leading, endPoint: .trailing)
            case .neutral:
                return LinearGradient(colors: [LGColor.textSecondary.opacity(0.8), LGColor.textPrimary.opacity(0.75)], startPoint: .leading, endPoint: .trailing)
            }
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(status.title.uppercased())
                    .font(LGTypography.chip)
                    .tracking(1.0)
                    .foregroundStyle(status.text)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(status.fill)
                    .overlay(
                        Capsule()
                            .stroke(status.border, lineWidth: 1)
                    )
                    .clipShape(Capsule())

                Text(status.detail)
                    .font(LGTypography.meta)
                    .foregroundStyle(LGColor.textPrimary.opacity(0.95))
                    .lineLimit(1)
            }

            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.09))
                        .frame(height: 10)

                    Capsule()
                        .fill(fillGradient)
                        .frame(width: max(8, width * fundedRatio), height: 10)

                    if let targetRatio {
                        Rectangle()
                            .fill(Color.white.opacity(0.68))
                            .frame(width: 2, height: 14)
                            .offset(x: max(0, min(width - 2, width * targetRatio - 1)), y: -2)
                    }

                    if let forecastRatio {
                        Circle()
                            .fill(status.tone == .critical ? PlanColors.roseLight : PlanColors.emeraldLight)
                            .frame(width: 10, height: 10)
                            .overlay(Circle().stroke(Color.white.opacity(0.65), lineWidth: 1))
                            .offset(x: max(0, min(width - 10, width * forecastRatio - 5)))
                    }
                }
            }
            .frame(height: 12)

            HStack {
                Text("0")
                    .font(LGTypography.caption)
                    .foregroundStyle(LGColor.textPrimary.opacity(0.95))
                Spacer()
                Text("Funded")
                    .font(LGTypography.caption)
                    .foregroundStyle(LGColor.textPrimary.opacity(0.95))
                Spacer()
                Text("Target")
                    .font(LGTypography.caption)
                    .foregroundStyle(LGColor.textPrimary.opacity(0.95))
                Spacer()
                Text("Forecast")
                    .font(LGTypography.caption)
                    .foregroundStyle(LGColor.textPrimary.opacity(0.95))
            }
        }
        .padding(10)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func goalFundingSummaryBand(current: Double, target: Double, remaining: Double, projected: Double?) -> some View {
        let forecastText = projected.map(formatCurrency) ?? "—"
        let forecastTone: PlanTone = {
            guard let projected else { return .slate }
            if target > 0, projected >= target { return .emerald }
            if target > 0, projected < target * 0.8 { return .rose }
            return .cyan
        }()

        return VStack(spacing: 8) {
            HStack(spacing: 10) {
                budgetMetric(label: "Funded", value: formatCurrency(current), tone: .emerald)
                budgetMetric(label: "Target", value: formatCurrency(target), tone: .cyan)
            }
            HStack(spacing: 10) {
                budgetMetric(label: "Remaining", value: formatCurrency(remaining), tone: remaining > 0 ? .slate : .emerald)
                budgetMetric(label: "Forecast EOM", value: forecastText, tone: forecastTone)
            }
        }
    }

    private func goalFundingStatus(current: Double, target: Double, projected: Double?) -> GoalFundingStatus {
        guard target > 0 else {
            return GoalFundingStatus(
                title: "No target",
                detail: "Set a goal target to track funding pace.",
                tone: .neutral,
                fill: LGColor.surface15,
                border: LGColor.border20,
                text: LGColor.textPrimary.opacity(0.95)
            )
        }

        if current >= target {
            return GoalFundingStatus(
                title: "Achieved",
                detail: "You've fully funded this target.",
                tone: .positive,
                fill: PlanColors.emerald.opacity(0.22),
                border: PlanColors.emerald.opacity(0.55),
                text: PlanColors.emeraldLight
            )
        }

        guard let projected else {
            return GoalFundingStatus(
                title: "In progress",
                detail: "Need \(formatCurrency(target - current)) more to hit the target.",
                tone: .warning,
                fill: PlanColors.amber.opacity(0.2),
                border: PlanColors.amber.opacity(0.55),
                text: PlanColors.amberLight
            )
        }

        if projected >= target {
            return GoalFundingStatus(
                title: "On pace",
                detail: "Projected to reach target by month end.",
                tone: .positive,
                fill: PlanColors.emerald.opacity(0.22),
                border: PlanColors.emerald.opacity(0.55),
                text: PlanColors.emeraldLight
            )
        }

        let shortfall = target - projected
        if projected >= target * 0.85 {
            return GoalFundingStatus(
                title: "At risk",
                detail: "Projected short by \(formatCurrency(shortfall)).",
                tone: .warning,
                fill: PlanColors.amber.opacity(0.24),
                border: PlanColors.amber.opacity(0.58),
                text: PlanColors.amberLight
            )
        }

        return GoalFundingStatus(
            title: "Off pace",
            detail: "Need \(formatCurrency(shortfall)) more to stay on target.",
            tone: .critical,
            fill: PlanColors.rose.opacity(0.24),
            border: PlanColors.rose.opacity(0.64),
            text: PlanColors.roseLight
        )
    }

    private func projectedGoalFunding(for goals: [GoalRecord]) -> Double? {
        let now = Date()
        let calendar = Calendar.current
        let monthStart = PlanDateHelper.startOfMonth(now)
        guard let nextMonth = calendar.date(byAdding: .month, value: 1, to: monthStart) else { return nil }
        let daysRemaining = max(0, calendar.dateComponents([.day], from: now, to: nextMonth).day ?? 0)

        var hasProjection = false
        var projectedTotal = 0.0

        for goal in goals {
            let cappedCurrent = min(goal.currentAmount, goal.targetAmount)

            if goal.status.uppercased() == "ACHIEVED" || cappedCurrent >= goal.targetAmount || goal.targetAmount <= 0 {
                projectedTotal += cappedCurrent
                continue
            }

            guard
                let startRaw = goal.startDate,
                let startDate = PlanDateHelper.parseISO(startRaw),
                startDate < now
            else {
                projectedTotal += cappedCurrent
                continue
            }

            let elapsedDays = max(1, calendar.dateComponents([.day], from: startDate, to: now).day ?? 1)
            let dailyFundingRate = cappedCurrent / Double(elapsedDays)
            let forecast = min(goal.targetAmount, cappedCurrent + (dailyFundingRate * Double(daysRemaining)))

            projectedTotal += forecast
            hasProjection = true
        }

        return hasProjection ? projectedTotal : nil
    }

    private var budgetScopeMenu: some View {
        Menu {
            ForEach(ExpenseChartScope.allCases) { scope in
                Button(scope.label) {
                    chartScope = scope
                }
            }
        } label: {
            filterValuePill(active: chartScope.label)
        }
    }

    private var budgetRowsMenu: some View {
        Menu {
            ForEach(BudgetRowFilter.allCases) { filter in
                Button(filter.label) {
                    budgetRowFilter = filter
                }
            }
        } label: {
            filterValuePill(active: budgetRowFilter.label)
        }
    }

    private var goalSortMenu: some View {
        Menu {
            ForEach(PlanGoalSortOption.allCases) { option in
                Button(option.label) {
                    sortOption = option
                }
            }
        } label: {
            filterValuePill(active: sortOption.label)
        }
    }

    private var budgetFiltersPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            filterRow(label: "Scope") { budgetScopeMenu }
            filterRow(label: "Rows") { budgetRowsMenu }

            HStack {
                Button(areBudgetDetailsCollapsed ? "Show rows" : "Hide rows") {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        areBudgetDetailsCollapsed.toggle()
                    }
                }
                .font(LGTypography.caption.weight(.semibold))
                .foregroundStyle(LGColor.textPrimary)
                .buttonStyle(.plain)

                Spacer(minLength: 0)

                if budgetAppliedFilterCount > 0 || areBudgetDetailsCollapsed {
                    Button("Clear filters") {
                        resetBudgetFilters()
                    }
                    .font(LGTypography.caption.weight(.semibold))
                    .foregroundStyle(LGColor.textPrimary)
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var goalFiltersPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            filterRow(label: "View") { goalCardFilterMenu }
            filterRow(label: "Status") { statusMenu }
            filterRow(label: "Type") { goalTypeMenu }
            filterRow(label: "Priority") { priorityMenu }
            filterRow(label: "Sort") { goalSortMenu }

            if goalAppliedFilterCount > 0 {
                Button("Clear filters") {
                    resetGoalFilters()
                }
                .font(LGTypography.caption.weight(.semibold))
                .foregroundStyle(LGColor.textPrimary)
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private var goalCardFilterMenu: some View {
        Menu {
            ForEach(GoalCardFilter.allCases) { filter in
                Button(filter.label) {
                    goalCardFilter = filter
                }
            }
        } label: {
            filterValuePill(active: goalCardFilter.label)
        }
    }

    private var statusMenu: some View {
        Menu {
            ForEach(GoalStatusFilter.allCases) { filter in
                Button(filter.label) {
                    selectedGoalStatus = filter
                }
            }
        } label: {
            filterValuePill(active: selectedGoalStatus.label)
        }
    }

    private var goalTypeMenu: some View {
        Menu {
            ForEach(goalTypeOptions) { option in
                Button(option.label) {
                    selectedGoalType = option.value
                }
            }
        } label: {
            filterValuePill(active: activeGoalTypeLabel)
        }
    }

    private var priorityMenu: some View {
        Menu {
            ForEach(GoalPriorityFilter.allCases) { filter in
                Button(filter.label) {
                    selectedGoalPriority = filter
                }
            }
        } label: {
            filterValuePill(active: selectedGoalPriority.label)
        }
    }

    private func filterValuePill(active: String) -> some View {
        HStack(spacing: 6) {
            Text(active)
                .font(LGTypography.control)
                .foregroundStyle(LGColor.textPrimary.opacity(0.95))
                .lineLimit(1)
            Image(systemName: "chevron.down")
                .font(LGTypography.caption.weight(.semibold))
                .foregroundStyle(LGColor.textPrimary.opacity(0.85))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial.opacity(0.36))
        .overlay(
            Capsule()
                .stroke(LGColor.border30, lineWidth: 1)
        )
        .clipShape(Capsule())
    }

    private func filterRow<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 12) {
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(LGColor.textSecondary)
                .frame(width: 72, alignment: .leading)
            content()
        }
    }

    private func iconControlPill(
        systemImage: String,
        active: Bool,
        badgeText: String?,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: systemImage)
                    .font(LGTypography.control.weight(.semibold))
                    .foregroundStyle(active ? LGColor.textPrimary.opacity(0.98) : LGColor.textPrimary.opacity(0.86))
                    .frame(width: 34, height: 34)
                    .background(.ultraThinMaterial.opacity(active ? 0.5 : 0.36))
                    .overlay(
                        Capsule()
                            .stroke(active ? LGColor.border30 : LGColor.border20.opacity(0.95), lineWidth: 1)
                    )
                    .clipShape(Capsule())

                if let badgeText {
                    Text(badgeText)
                        .font(LGTypography.chip.weight(.semibold))
                        .foregroundStyle(LGColor.textPrimary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Color(red: 0.2, green: 0.82, blue: 0.55).opacity(0.85))
                        .clipShape(Capsule())
                        .offset(x: 5, y: -5)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }

    private func resetBudgetFilters() {
        chartScope = .all
        budgetRowFilter = .all
        areBudgetDetailsCollapsed = false
    }

    private func resetGoalFilters() {
        goalCardFilter = .all
        selectedGoalStatus = .all
        selectedGoalType = "all"
        selectedGoalPriority = .all
    }

    // MARK: - Shared components

    private func fundingBar(current: Double, target: Double) -> some View {
        let safeTarget = target <= 0 ? max(current, 1) : target
        let ratio = max(0, min(current / safeTarget, 1))

        return VStack(spacing: 4) {
            HStack {
                Text("Saved")
                    .font(LGTypography.caption)
                    .foregroundStyle(LGColor.textSecondary.opacity(0.95))
                Spacer()
                Text(formatCurrency(current))
                    .font(LGTypography.amountCompact)
                    .monospacedDigit()
                    .foregroundStyle(LGColor.textPrimary)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 6)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [PlanColors.emerald, PlanColors.cyan],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: proxy.size.width * ratio, height: 6)
                }
            }
            .frame(height: 6)

            HStack {
                Text("Target · \(formatCurrency(target))")
                    .font(LGTypography.caption)
                    .foregroundStyle(LGColor.textSecondary.opacity(0.92))
                Spacer()
            }
        }
    }

    private func statusBadge(_ status: String) -> some View {
        let (bg, fg) = statusBadgeColors(status)
        return Text(statusLabel(status))
            .font(LGTypography.chip)
            .tracking(0.8)
            .foregroundStyle(fg)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(bg)
            .clipShape(Capsule())
    }

    private func statPill(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(LGTypography.amountCompact)
                .monospacedDigit()
                .foregroundStyle(LGColor.textPrimary)
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(LGColor.textSecondary.opacity(0.94))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func pipelineRow(label: String, value: Int, color: Color) -> some View {
        HStack {
            Text(label.uppercased())
                .font(LGTypography.caption)
                .tracking(1.0)
                .foregroundStyle(color)
            Spacer()
            Text("\(value)")
                .font(LGTypography.amountCompact)
                .monospacedDigit()
                .foregroundStyle(LGColor.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func detailCell(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(LGColor.textSecondary.opacity(0.92))
            Text(value)
                .font(LGTypography.amountCompact)
                .monospacedDigit()
                .foregroundStyle(LGColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func emptyState(text: String) -> some View {
        Text(text)
            .font(LGTypography.meta)
            .foregroundStyle(LGColor.textPrimary.opacity(0.84))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
    }

    private func currencySegmentedPill() -> some View {
        HStack(spacing: 4) {
            ForEach(activeCurrencies, id: \.self) { currency in
                let isActive = currency == activeCurrency
                Button {
                    guard currency != activeCurrency else { return }
                    selectedCurrency = currency
                } label: {
                    Text(currency)
                        .font(LGTypography.caption.weight(.semibold))
                        .tracking(1.0)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(isActive ? PlanColors.emeraldLight : LGColor.textPrimary.opacity(0.7))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(isActive ? PlanColors.emerald.opacity(0.2) : Color.clear)
                        .overlay(
                            Capsule()
                                .stroke(isActive ? PlanColors.emerald.opacity(0.6) : Color.clear, lineWidth: 1)
                        )
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(.ultraThinMaterial.opacity(0.4))
        .overlay(Capsule().stroke(LGColor.border30.opacity(0.95), lineWidth: 1))
        .clipShape(Capsule())
        .fixedSize(horizontal: true, vertical: false)
    }

    // MARK: - Helpers

    private func expenses(for month: Date) -> [LedgerEntry] {
        let calendar = Calendar.current
        let start = PlanDateHelper.startOfMonth(month)
        guard let end = calendar.date(byAdding: .month, value: 1, to: start) else { return [] }
        let base = appState.currencyPreferences.baseCurrency

        return appState.ledgerEntries.filter { entry in
            let kind = (entry.kind ?? "").uppercased()
            guard kind == "EXPENSE" else { return false }
            let currency = entry.currency ?? base
            guard currency == activeCurrency else { return false }
            guard let date = InsightAnalytics.parsedDate(from: entry.dateLabel) else { return false }
            return date >= start && date < end
        }
    }

    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = activeCurrency
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "$\(Int(value))"
    }

    private func statusBadgeColors(_ status: String) -> (Color, Color) {
        switch status.uppercased() {
        case "PAID", "ACHIEVED":
            return (PlanColors.emerald.opacity(0.25), PlanColors.emeraldLight)
        case "DUE":
            return (PlanColors.rose.opacity(0.25), PlanColors.roseLight)
        case "SCHEDULED", "IN_PROGRESS":
            return (PlanColors.amber.opacity(0.25), PlanColors.amberLight)
        default:
            return (LGColor.surface15, LGColor.textPrimary.opacity(0.86))
        }
    }

    private func statusLabel(_ status: String) -> String {
        switch status.uppercased() {
        case "NOT_STARTED": return "NOT STARTED"
        case "IN_PROGRESS": return "IN PROGRESS"
        case "ABANDONED": return "ON HOLD"
        default: return status.uppercased()
        }
    }

    private func goalTypeLabel(_ type: String) -> String {
        switch type.uppercased() {
        case "SAVINGS": return "Savings"
        case "DEBT_PAYOFF": return "Debt payoff"
        case "INVESTMENT": return "Investment"
        case "EXPENSE_REDUCTION": return "Expense reduction"
        case "INCOME_INCREASE": return "Income increase"
        case "EMERGENCY_FUND": return "Emergency fund"
        default: return "Other"
        }
    }

    private func priorityLabel(_ priority: Int) -> String {
        switch priority {
        case 1: return "High"
        case 2: return "Medium"
        default: return "Low"
        }
    }
}

private struct MonthlyBudgetSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let defaultCurrency: String
    let currencyOptions: [String]
    let groupOptions: [String]
    let defaultMonth: Date

    @State private var selectedCurrency: String
    @State private var selectedMonth: Date
    @State private var budgetDrafts: [String: String] = [:]
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(
        defaultCurrency: String,
        currencyOptions: [String],
        groupOptions: [String],
        defaultMonth: Date
    ) {
        self.defaultCurrency = defaultCurrency
        self.currencyOptions = currencyOptions
        self.groupOptions = groupOptions
        self.defaultMonth = defaultMonth

        let normalizedCurrency = currencyOptions.contains(defaultCurrency) ? defaultCurrency : (currencyOptions.first ?? defaultCurrency)
        _selectedCurrency = State(initialValue: normalizedCurrency)
        _selectedMonth = State(initialValue: PlanDateHelper.startOfMonth(defaultMonth))
    }

    private var monthToken: String {
        PlanDateHelper.monthToken(selectedMonth)
    }

    private var baseCurrency: String {
        appState.currencyPreferences.baseCurrency
    }

    private var budgetsByGroup: [String: Double] {
        Dictionary(
            appState.budgets
                .filter { $0.currency == selectedCurrency && $0.month.hasPrefix(monthToken) }
                .map { ($0.group, $0.amount) },
            uniquingKeysWith: { _, last in last }
        )
    }

    private var spentByGroup: [String: Double] {
        Dictionary(
            grouping: appState.ledgerEntries.filter { entry in
                let kind = (entry.kind ?? "").uppercased()
                guard kind == "EXPENSE" else { return false }
                guard (entry.currency ?? baseCurrency) == selectedCurrency else { return false }
                guard let date = InsightAnalytics.parsedDate(from: entry.dateLabel) else { return false }
                return PlanDateHelper.monthToken(date) == monthToken
            },
            by: \.category
        ).mapValues { rows in
            rows.reduce(0.0) { $0 + abs($1.amount) }
        }
    }

    private var allGroups: [String] {
        let merged = Set(groupOptions)
            .union(budgetsByGroup.keys)
            .union(spentByGroup.keys)
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let sorted = merged.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
        return sorted.isEmpty ? ["General"] : sorted
    }

    private var totalBudget: Double {
        allGroups.reduce(0.0) { $0 + (draftAmount(for: $1) ?? budgetsByGroup[$1] ?? 0) }
    }

    private var totalSpent: Double {
        spentByGroup.values.reduce(0.0, +)
    }

    private var remaining: Double {
        totalBudget - totalSpent
    }

    private var progressRatio: Double {
        guard totalBudget > 0 else { return 0 }
        return min(totalSpent / totalBudget, 1.0)
    }

    private var canSave: Bool {
        !isSaving
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    LGPanel(variant: .graphite) {
                        VStack(alignment: .leading, spacing: 14) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("BUDGET")
                                    .font(LGTypography.caption)
                                    .tracking(2.2)
                                    .foregroundStyle(planBreakdownTealLabel)
                                Text("Monthly budgets")
                                    .font(LGTypography.cardTitle.weight(.semibold))
                                    .foregroundStyle(LGColor.textPrimary)
                            }

                            HStack(spacing: 8) {
                                budgetMetaPill(value: "\(allGroups.count) groups", icon: "square.grid.2x2.fill")
                                budgetMetaPill(value: selectedCurrency, icon: "dollarsign.circle.fill")
                            }

                            budgetFieldBlock(label: "Month", isEditable: true) {
                                monthStepperPill
                            }

                            if currencyOptions.count > 1 {
                                budgetFieldBlock(label: "Currency", isEditable: true) {
                                    currencyPill
                                }
                            }

                            budgetCashflowCard

                            if let errorMessage {
                                budgetStatusNote(errorMessage, tone: PlanColors.roseLight)
                            }

                            HStack {
                                Spacer(minLength: 0)
                                Button {
                                    Task { await clearAllBudgets() }
                                } label: {
                                    Text("Clear all")
                                        .font(LGTypography.control)
                                        .foregroundStyle(LGColor.textPrimary)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(LGColor.surface05)
                                        .overlay(
                                            Capsule()
                                                .stroke(LGColor.border10, lineWidth: 1)
                                        )
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                                .disabled(isSaving)
                            }

                            ForEach(allGroups, id: \.self) { group in
                                budgetRow(group: group)
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(LGColor.textPrimary)
                        .font(LGTypography.control)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await saveAllBudgets() }
                    } label: {
                        if isSaving {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("Save")
                        }
                    }
                    .foregroundStyle(LGColor.textPrimary)
                    .font(LGTypography.control)
                    .disabled(!canSave)
                }
            }
            .onAppear {
                seedDrafts()
            }
            .onChange(of: selectedCurrency) { _, _ in
                seedDrafts()
            }
            .onChange(of: selectedMonth) { _, _ in
                seedDrafts()
            }
        }
    }

    private var currencyPill: some View {
        HStack(spacing: 4) {
            ForEach(currencyOptions, id: \.self) { currency in
                let active = currency == selectedCurrency
                Button {
                    selectedCurrency = currency
                } label: {
                    Text(currency)
                        .font(LGTypography.caption.weight(.semibold))
                        .tracking(1.0)
                        .foregroundStyle(active ? PlanColors.emeraldLight : LGColor.textPrimary.opacity(0.7))
                        .frame(minWidth: 56)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 8)
                        .background(active ? PlanColors.emerald.opacity(0.2) : Color.clear)
                        .overlay(
                            Capsule()
                                .stroke(active ? PlanColors.emerald.opacity(0.6) : Color.clear, lineWidth: 1)
                        )
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(LGColor.surface05)
        .overlay(Capsule().stroke(LGColor.border10, lineWidth: 1))
        .clipShape(Capsule())
    }

    private var monthStepperPill: some View {
        HStack(spacing: 8) {
            Button {
                selectedMonth = PlanDateHelper.shiftMonth(selectedMonth, by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(LGTypography.control.weight(.semibold))
                    .foregroundStyle(LGColor.textPrimary.opacity(0.9))
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)

            Text(PlanDateHelper.monthLabel(selectedMonth))
                .font(LGTypography.control.weight(.regular))
                .foregroundStyle(LGColor.textPrimary)
                .lineLimit(1)
                .frame(minWidth: 82, alignment: .center)

            Button {
                selectedMonth = PlanDateHelper.shiftMonth(selectedMonth, by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(LGTypography.control.weight(.semibold))
                    .foregroundStyle(LGColor.textPrimary.opacity(0.9))
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .frame(minHeight: 52)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(planBreakdownTealLabel.opacity(0.24), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var budgetCashflowCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("BUDGET CASHFLOW")
                        .font(LGTypography.caption)
                        .tracking(2.0)
                        .foregroundStyle(LGColor.textSecondary.opacity(0.95))
                    Text(formatCurrency(totalSpent))
                        .font(.system(size: 18, weight: .regular, design: .default))
                        .monospacedDigit()
                        .foregroundStyle(LGColor.textPrimary)
                    Text(totalBudget > 0
                         ? "of \(formatCurrency(totalBudget)) budget · \(Int((progressRatio * 100).rounded()))% used"
                         : "No budget set")
                        .font(LGTypography.meta)
                        .foregroundStyle(LGColor.textSecondary.opacity(0.95))
                }
                Spacer(minLength: 0)
                if totalBudget > 0 {
                    Text("\(remaining >= 0 ? "Remaining" : "Over") \(formatCurrency(abs(remaining)))")
                        .font(LGTypography.control)
                        .foregroundStyle(remaining >= 0 ? PlanColors.cyan : PlanColors.roseLight)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(LGColor.surface15)
                        .clipShape(Capsule())
                }
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 6)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [PlanColors.cyan, PlanColors.rose],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(8, proxy.size.width * progressRatio), height: 6)
                }
            }
            .frame(height: 6)
        }
        .padding(12)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func budgetRow(group: String) -> some View {
        let budget = draftAmount(for: group) ?? budgetsByGroup[group] ?? 0
        let spent = spentByGroup[group] ?? 0
        let remainingAmount = budget - spent

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(group)
                            .font(LGTypography.control.weight(.semibold))
                            .foregroundStyle(LGColor.textPrimary)
                        Text("EXPENSE")
                            .font(LGTypography.chip)
                            .tracking(1.0)
                            .foregroundStyle(PlanColors.roseLight.opacity(0.95))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(PlanColors.rose.opacity(0.2))
                            .overlay(
                                Capsule()
                                    .stroke(PlanColors.rose.opacity(0.45), lineWidth: 0.8)
                            )
                            .clipShape(Capsule())
                    }

                    Text("Spent \(formatCurrency(spent))")
                        .font(LGTypography.meta)
                        .foregroundStyle(.white.opacity(0.84))
                }

                Spacer(minLength: 12)

                TextField("0", text: Binding(
                    get: { budgetDrafts[group] ?? (budget > 0 ? Self.formatAmountInput(budget) : "") },
                    set: { budgetDrafts[group] = $0 }
                ))
                .keyboardType(.decimalPad)
                .font(LGTypography.amountCompact)
                .multilineTextAlignment(.trailing)
                .frame(width: 98)
                .planEditorFieldStyle()
            }

            HStack {
                budgetInlineMetric(label: "Budget", value: formatCurrency(budget))
                Spacer(minLength: 8)
                budgetInlineMetric(
                    label: remainingAmount >= 0 ? "Remaining" : "Over",
                    value: formatCurrency(abs(remainingAmount)),
                    valueColor: remainingAmount >= 0 ? PlanColors.cyan : PlanColors.roseLight
                )
            }
        }
        .padding(12)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func budgetFieldBlock<Content: View>(label: String, isEditable: Bool, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Text(label.uppercased())
                    .font(LGTypography.caption)
                    .tracking(1.8)
                    .foregroundStyle(planBreakdownTealLabel)

                Spacer(minLength: 8)

                Text(isEditable ? "EDIT" : "LOCKED")
                    .font(LGTypography.caption)
                    .tracking(1.6)
                    .foregroundStyle(isEditable ? planBreakdownTealSecondary : LGColor.textMuted.opacity(0.8))
            }
            content()
        }
    }

    private func budgetMetaPill(value: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(LGTypography.caption)
                .foregroundStyle(planBreakdownTealSecondary)

            Text(value)
                .font(LGTypography.meta)
                .foregroundStyle(LGColor.textPrimary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func budgetStatusNote(_ text: String, tone: Color = planBreakdownTealSecondary) -> some View {
        Text(text)
            .font(LGTypography.meta)
            .foregroundStyle(tone)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LGColor.surface05)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(LGColor.border10, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func budgetInlineMetric(label: String, value: String, valueColor: Color = LGColor.textPrimary) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased())
                .font(LGTypography.caption)
                .tracking(1.4)
                .foregroundStyle(planBreakdownTealLabel)
            Text(value)
                .font(LGTypography.control.weight(.regular))
                .monospacedDigit()
                .foregroundStyle(valueColor)
        }
    }

    private func seedDrafts() {
        var next: [String: String] = [:]
        for group in allGroups {
            let value = budgetsByGroup[group] ?? 0
            next[group] = value > 0 ? Self.formatAmountInput(value) : ""
        }
        budgetDrafts = next
    }

    private func draftAmount(for group: String) -> Double? {
        Self.parseMoney(budgetDrafts[group] ?? "")
    }

    private func saveAllBudgets() async {
        guard !isSaving else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            for group in allGroups {
                let current = budgetsByGroup[group] ?? 0
                let updated = draftAmount(for: group) ?? 0
                if abs(current - updated) < 0.01 { continue }
                try await appState.createBudget(
                    group: group,
                    month: selectedMonth,
                    amount: updated,
                    currency: selectedCurrency
                )
            }
            seedDrafts()
        } catch {
            if let localized = error as? LocalizedError, let message = localized.errorDescription {
                errorMessage = message
            } else {
                errorMessage = "Unable to save budgets right now."
            }
        }
    }

    private func clearAllBudgets() async {
        guard !isSaving else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            for group in allGroups where (budgetsByGroup[group] ?? 0) > 0 {
                try await appState.createBudget(
                    group: group,
                    month: selectedMonth,
                    amount: 0,
                    currency: selectedCurrency
                )
            }
            seedDrafts()
        } catch {
            if let localized = error as? LocalizedError, let message = localized.errorDescription {
                errorMessage = message
            } else {
                errorMessage = "Unable to clear budgets right now."
            }
        }
    }

    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = selectedCurrency
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "\(selectedCurrency) \(Int(value))"
    }

    private static func parseMoney(_ raw: String) -> Double? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        let cleaned = trimmed.replacingOccurrences(of: ",", with: "")
        guard let value = Double(cleaned), value >= 0, value.isFinite else { return nil }
        return value
    }

    private static func formatAmountInput(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        if rounded.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(rounded))
        }
        return String(format: "%.2f", rounded)
    }
}

private struct EditGoalProgressSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let goal: GoalRecord

    @State private var currentAmountText: String
    @State private var notesText: String
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(goal: GoalRecord) {
        self.goal = goal
        _currentAmountText = State(initialValue: Self.formatAmountInput(goal.currentAmount))
        _notesText = State(initialValue: goal.notes ?? "")
    }

    private var parsedCurrentAmount: Double? {
        Self.parseMoney(currentAmountText)
    }

    private var progressRatio: Double {
        guard let current = parsedCurrentAmount, goal.targetAmount > 0 else { return 0 }
        return min(max(current / goal.targetAmount, 0), 1)
    }

    private var canSave: Bool {
        !isSaving && parsedCurrentAmount != nil
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    LGPanel(
                        title: "Goal details",
                        subtitle: goal.name,
                        variant: .midnight,
                        titleWeight: .semibold
                    ) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                detailMetric(label: "Current", value: formatCurrency(parsedCurrentAmount ?? goal.currentAmount))
                                detailMetric(label: "Target", value: formatCurrency(goal.targetAmount))
                            }

                            HStack(spacing: 10) {
                                detailMetric(label: "Type", value: goalTypeLabel(goal.type))
                                detailMetric(label: "Status", value: goalStatusLabel(goal.status))
                            }
                            HStack(spacing: 10) {
                                detailMetric(label: "Priority", value: priorityLabel(goal.priority))
                                detailMetric(label: "Due", value: goal.targetDate.map(PlanDateHelper.shortDate) ?? "No due date")
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Progress")
                                    .font(LGTypography.caption)
                                    .foregroundStyle(LGColor.textSecondary.opacity(0.95))
                                HStack {
                                    Text("\(Int((progressRatio * 100).rounded()))% funded")
                                        .font(LGTypography.amountCompact)
                                        .monospacedDigit()
                                        .foregroundStyle(LGColor.textPrimary.opacity(0.95))
                                    Spacer()
                                    Text("Remaining \(formatCurrency(max(goal.targetAmount - (parsedCurrentAmount ?? goal.currentAmount), 0)))")
                                        .font(LGTypography.caption)
                                        .foregroundStyle(LGColor.textPrimary.opacity(0.9))
                                }
                                progressBar(current: parsedCurrentAmount ?? goal.currentAmount, target: goal.targetAmount)
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Current funded amount")
                                    .font(LGTypography.caption)
                                    .foregroundStyle(LGColor.textSecondary.opacity(0.95))
                                TextField("0.00", text: $currentAmountText)
                                    .keyboardType(.decimalPad)
                                    .font(LGTypography.body)
                                    .monospacedDigit()
                                    .planInputStyle()
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Notes")
                                    .font(LGTypography.caption)
                                    .foregroundStyle(LGColor.textSecondary.opacity(0.95))
                                TextField("Optional update note", text: $notesText, axis: .vertical)
                                    .font(LGTypography.control)
                                    .foregroundStyle(LGColor.textPrimary)
                                    .lineLimit(2...4)
                                    .planInputStyle()
                            }

                            if let errorMessage {
                                Text(errorMessage)
                                    .font(LGTypography.meta)
                                    .foregroundStyle(PlanColors.roseLight)
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Edit Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(LGColor.textPrimary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "Updating..." : "Update") {
                        Task { await save() }
                    }
                    .disabled(!canSave)
                    .foregroundStyle(canSave ? LGColor.textPrimary : LGColor.textSecondary)
                }
            }
        }
    }

    private func save() async {
        guard !isSaving, let currentAmount = parsedCurrentAmount else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            let notesValue = notesText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : notesText
            try await appState.updateGoalProgress(
                id: goal.id,
                currentAmount: currentAmount,
                notes: notesValue
            )
            dismiss()
        } catch {
            if let localized = error as? LocalizedError, let message = localized.errorDescription {
                errorMessage = message
            } else {
                errorMessage = "Unable to update progress right now."
            }
        }
    }

    private func detailMetric(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased())
                .font(LGTypography.caption)
                .tracking(0.9)
                .foregroundStyle(LGColor.textPrimary.opacity(0.95))
            Text(value)
                .font(LGTypography.amountCompact)
                .monospacedDigit()
                .foregroundStyle(LGColor.textPrimary.opacity(0.95))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func progressBar(current: Double, target: Double) -> some View {
        let safeTarget = target <= 0 ? max(current, 1) : target
        let ratio = max(0, min(current / safeTarget, 1))
        return GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.1))
                    .frame(height: 6)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [PlanColors.emerald, PlanColors.cyan],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: proxy.size.width * ratio, height: 6)
            }
        }
        .frame(height: 6)
    }

    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = goal.currency ?? "USD"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "$\(Int(value))"
    }

    private static func parseMoney(_ raw: String) -> Double? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let cleaned = trimmed.replacingOccurrences(of: ",", with: "")
        guard let value = Double(cleaned), value >= 0, value.isFinite else { return nil }
        return value
    }

    private static func formatAmountInput(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        if rounded.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(rounded))
        }
        return String(format: "%.2f", rounded)
    }

    private func goalTypeLabel(_ type: String) -> String {
        switch type.uppercased() {
        case "SAVINGS": return "Savings"
        case "DEBT_PAYOFF": return "Debt payoff"
        case "INVESTMENT": return "Investment"
        case "EXPENSE_REDUCTION": return "Expense reduction"
        case "INCOME_INCREASE": return "Income increase"
        case "EMERGENCY_FUND": return "Emergency fund"
        default: return "Other"
        }
    }

    private func goalStatusLabel(_ status: String) -> String {
        switch status.uppercased() {
        case "NOT_STARTED": return "Not started"
        case "IN_PROGRESS": return "In progress"
        case "ACHIEVED": return "Achieved"
        case "ABANDONED": return "On hold"
        default: return status.capitalized
        }
    }

    private func priorityLabel(_ value: Int) -> String {
        switch value {
        case 1: return "High"
        case 2: return "Medium"
        default: return "Low"
        }
    }
}

private struct AddGoalSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let defaultCurrency: String
    let currencyOptions: [String]

    @State private var name = ""
    @State private var selectedType = "SAVINGS"
    @State private var selectedStatus = "NOT_STARTED"
    @State private var selectedCurrency: String
    @State private var targetAmount = ""
    @State private var currentAmount = "0"
    @State private var includeTargetDate = false
    @State private var targetDate = Date()
    @State private var priority = 3
    @State private var notes = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(defaultCurrency: String, currencyOptions: [String]) {
        self.defaultCurrency = defaultCurrency
        self.currencyOptions = currencyOptions
        _selectedCurrency = State(initialValue: currencyOptions.contains(defaultCurrency) ? defaultCurrency : (currencyOptions.first ?? defaultCurrency))
    }

    private var parsedTargetAmount: Double? { Self.parseMoney(targetAmount) }
    private var parsedCurrentAmount: Double { Self.parseMoney(currentAmount) ?? 0 }

    private var canSave: Bool {
        !isSaving
            && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (parsedTargetAmount ?? 0) > 0
            && parsedCurrentAmount >= 0
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    LGPanel(title: "New goal", subtitle: "Create a milestone and start funding", variant: .midnight, titleWeight: .semibold) {
                        VStack(alignment: .leading, spacing: 12) {
                            labeledTextField(label: "Goal name", text: $name, placeholder: "Emergency fund")

                            menuField(
                                label: "Type",
                                value: typeLabel(selectedType),
                                options: Self.goalTypeOptions.map { $0.id },
                                optionLabel: typeLabel,
                                onSelect: { selectedType = $0 }
                            )

                            menuField(
                                label: "Status",
                                value: statusLabel(selectedStatus),
                                options: Self.goalStatusOptions.map { $0.id },
                                optionLabel: statusLabel,
                                onSelect: { selectedStatus = $0 }
                            )

                            menuField(
                                label: "Currency",
                                value: selectedCurrency,
                                options: currencyOptions,
                                optionLabel: { $0 },
                                onSelect: { selectedCurrency = $0 }
                            )

                            HStack(spacing: 10) {
                                labeledTextField(
                                    label: "Target amount",
                                    text: $targetAmount,
                                    placeholder: "0.00",
                                    keyboard: .decimalPad,
                                    monospaced: true
                                )
                                labeledTextField(
                                    label: "Current amount",
                                    text: $currentAmount,
                                    placeholder: "0.00",
                                    keyboard: .decimalPad,
                                    monospaced: true
                                )
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Toggle("Add target date", isOn: $includeTargetDate)
                                    .toggleStyle(.switch)
                                    .font(LGTypography.control)
                                    .foregroundStyle(LGColor.textPrimary)
                                if includeTargetDate {
                                    DatePicker("", selection: $targetDate, displayedComponents: .date)
                                        .labelsHidden()
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .planInputStyle()
                                }
                            }

                            menuField(
                                label: "Priority",
                                value: priorityLabel(priority),
                                options: ["1", "2", "3"],
                                optionLabel: { priorityLabel(Int($0) ?? 3) },
                                onSelect: { priority = Int($0) ?? 3 }
                            )

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Notes")
                                    .font(LGTypography.caption)
                                    .foregroundStyle(LGColor.textSecondary)
                                TextEditor(text: $notes)
                                    .frame(minHeight: 90)
                                    .scrollContentBackground(.hidden)
                                    .font(LGTypography.control)
                                    .planInputStyle()
                            }

                            if let errorMessage {
                                Text(errorMessage)
                                    .font(LGTypography.meta)
                                    .foregroundStyle(PlanColors.roseLight)
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Add Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(LGColor.textPrimary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "Saving..." : "Save") {
                        Task { await saveGoal() }
                    }
                    .disabled(!canSave)
                    .foregroundStyle(canSave ? LGColor.textPrimary : LGColor.textSecondary)
                }
            }
        }
    }

    @ViewBuilder
    private func labeledTextField(
        label: String,
        text: Binding<String>,
        placeholder: String,
        keyboard: UIKeyboardType = .default,
        monospaced: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(LGColor.textSecondary)
            if monospaced {
                TextField(placeholder, text: text)
                    .keyboardType(keyboard)
                    .font(LGTypography.body)
                    .monospacedDigit()
                    .planInputStyle()
            } else {
                TextField(placeholder, text: text)
                    .keyboardType(keyboard)
                    .font(LGTypography.control)
                    .planInputStyle()
            }
        }
    }

    @ViewBuilder
    private func menuField(
        label: String,
        value: String,
        options: [String],
        optionLabel: @escaping (String) -> String,
        onSelect: @escaping (String) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(LGColor.textSecondary)
            Menu {
                ForEach(options, id: \.self) { option in
                    Button(optionLabel(option)) { onSelect(option) }
                }
            } label: {
                HStack(spacing: 8) {
                    Text(value)
                        .font(LGTypography.control)
                        .foregroundStyle(LGColor.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(LGTypography.caption.weight(.semibold))
                        .foregroundStyle(LGColor.textSecondary)
                }
                .planInputStyle()
            }
        }
    }

    private func saveGoal() async {
        guard !isSaving, let target = parsedTargetAmount else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            try await appState.createGoal(
                name: name,
                type: selectedType,
                status: selectedStatus,
                currency: selectedCurrency,
                targetAmount: target,
                currentAmount: parsedCurrentAmount,
                targetDate: includeTargetDate ? targetDate : nil,
                priority: priority,
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : notes
            )
            dismiss()
        } catch {
            if let localized = error as? LocalizedError, let message = localized.errorDescription {
                errorMessage = message
            } else {
                errorMessage = "Unable to save goal right now."
            }
        }
    }

    private func typeLabel(_ type: String) -> String {
        Self.goalTypeOptions.first(where: { $0.id == type })?.label ?? "Other"
    }

    private func statusLabel(_ status: String) -> String {
        Self.goalStatusOptions.first(where: { $0.id == status })?.label ?? "Not started"
    }

    private func priorityLabel(_ value: Int) -> String {
        switch value {
        case 1: return "High"
        case 2: return "Medium"
        default: return "Low"
        }
    }

    private static func parseMoney(_ raw: String) -> Double? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let cleaned = trimmed.replacingOccurrences(of: ",", with: "")
        guard let value = Double(cleaned), value >= 0, value.isFinite else { return nil }
        return value
    }

    private static let goalTypeOptions: [(id: String, label: String)] = [
        ("SAVINGS", "Savings"),
        ("DEBT_PAYOFF", "Debt payoff"),
        ("INVESTMENT", "Investment"),
        ("EXPENSE_REDUCTION", "Expense reduction"),
        ("INCOME_INCREASE", "Income increase"),
        ("EMERGENCY_FUND", "Emergency fund"),
        ("OTHER", "Other")
    ]

    private static let goalStatusOptions: [(id: String, label: String)] = [
        ("NOT_STARTED", "Not started"),
        ("IN_PROGRESS", "In progress"),
        ("ACHIEVED", "Achieved"),
        ("ABANDONED", "On hold")
    ]
}

private extension View {
    func planInputStyle() -> some View {
        self
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(LGColor.surface10)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(LGColor.border20, lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .foregroundStyle(LGColor.textPrimary)
    }

    func planEditorFieldStyle(isEditable: Bool = true) -> some View {
        self
            .padding(.horizontal, 12)
            .frame(minHeight: 52, alignment: .leading)
            .background(LGColor.surface05)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isEditable ? planBreakdownTealLabel.opacity(0.24) : LGColor.border10, lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .foregroundStyle(LGColor.textPrimary)
            .opacity(isEditable ? 1 : 0.76)
    }
}

private struct BudgetChartPoint: Identifiable {
    let label: String
    let value: Double
    let color: Color

    var id: String { label }
}

private struct GoalProgressPoint: Identifiable {
    let name: String
    let progressPercent: Double

    var id: String { name }
}

private struct PlanFilterOption: Identifiable {
    let value: String
    let label: String

    var id: String { value }
}

private enum GoalStatusFilter: String, CaseIterable, Identifiable {
    case all
    case notStarted
    case inProgress
    case achieved
    case onHold

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "All"
        case .notStarted: return "Not started"
        case .inProgress: return "In progress"
        case .achieved: return "Achieved"
        case .onHold: return "On hold"
        }
    }

    func matches(_ status: String) -> Bool {
        let normalized = status.uppercased()
        switch self {
        case .all: return true
        case .notStarted: return normalized == "NOT_STARTED"
        case .inProgress: return normalized == "IN_PROGRESS"
        case .achieved: return normalized == "ACHIEVED"
        case .onHold: return normalized == "ABANDONED"
        }
    }
}

private enum GoalPriorityFilter: String, CaseIterable, Identifiable {
    case all
    case high
    case medium
    case low

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "All"
        case .high: return "High"
        case .medium: return "Medium"
        case .low: return "Low"
        }
    }

    func matches(_ priority: Int) -> Bool {
        switch self {
        case .all: return true
        case .high: return priority == 1
        case .medium: return priority == 2
        case .low: return priority >= 3
        }
    }
}

private enum BudgetRowFilter: String, CaseIterable, Identifiable {
    case all
    case overBudget
    case nearLimit
    case onTrack
    case noBudget

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "All"
        case .overBudget: return "Over"
        case .nearLimit: return "Near"
        case .onTrack: return "On track"
        case .noBudget: return "No budget"
        }
    }

    func matches(budget: Double, spent: Double) -> Bool {
        switch self {
        case .all:
            return true
        case .overBudget:
            return budget > 0 && spent > budget
        case .nearLimit:
            guard budget > 0 else { return false }
            let ratio = spent / budget
            return ratio >= 0.8 && ratio <= 1.0
        case .onTrack:
            guard budget > 0 else { return false }
            return spent / budget < 0.8
        case .noBudget:
            return budget <= 0
        }
    }
}

private enum ExpenseChartScope: String, CaseIterable, Identifiable {
    case all
    case top3

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "All"
        case .top3: return "Top 3"
        }
    }
}

private enum GoalCardFilter: String, CaseIterable, Identifiable {
    case all
    case active
    case upcoming
    case achieved
    case highPriority

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "All goals"
        case .active: return "Active"
        case .upcoming: return "Upcoming"
        case .achieved: return "Achieved"
        case .highPriority: return "High priority"
        }
    }

    func matches(_ goal: GoalRecord) -> Bool {
        switch self {
        case .all:
            return true
        case .active:
            return goal.status.uppercased() == "IN_PROGRESS"
        case .upcoming:
            return goal.status.uppercased() == "NOT_STARTED"
        case .achieved:
            return goal.status.uppercased() == "ACHIEVED"
        case .highPriority:
            return goal.priority == 1
        }
    }
}

private enum PlanGoalSortOption: String, CaseIterable, Identifiable {
    case priorityHighFirst
    case priorityLowFirst
    case progressHighFirst
    case targetDateSoonest

    var id: String { rawValue }

    var label: String {
        switch self {
        case .priorityHighFirst: return "Priority high"
        case .priorityLowFirst: return "Priority low"
        case .progressHighFirst: return "Progress high"
        case .targetDateSoonest: return "Due soon"
        }
    }
}

// MARK: - Colors matching web platform

private enum PlanColors {
    static let emerald = Color(red: 0.20, green: 0.83, blue: 0.60)       // emerald-400
    static let emeraldLight = Color(red: 0.78, green: 1.0, blue: 0.88)   // emerald-200
    static let cyan = Color(red: 0.34, green: 0.82, blue: 0.98)          // cyan-400
    static let rose = Color(red: 0.98, green: 0.44, blue: 0.56)          // rose-400
    static let roseDark = Color(red: 0.88, green: 0.24, blue: 0.40)      // rose-600
    static let roseLight = Color(red: 1.0, green: 0.80, blue: 0.86)      // rose-200
    static let amber = Color(red: 0.98, green: 0.75, blue: 0.14)         // amber-400
    static let amberLight = Color(red: 1.0, green: 0.92, blue: 0.72)     // amber-200
}

private enum PlanTone {
    case emerald, cyan, rose, slate

    var textColor: Color {
        switch self {
        case .emerald: return PlanColors.emeraldLight
        case .cyan: return PlanColors.cyan
        case .rose: return PlanColors.roseLight
        case .slate: return LGColor.textPrimary
        }
    }
}

private struct BudgetHealthStatus {
    let title: String
    let detail: String
    let isOver: Bool
    let fill: Color
    let border: Color
    let text: Color
}

private enum GoalHealthTone {
    case positive
    case warning
    case critical
    case neutral
}

private struct GoalFundingStatus {
    let title: String
    let detail: String
    let tone: GoalHealthTone
    let fill: Color
    let border: Color
    let text: Color
}

// MARK: - Date helpers

private enum PlanDateHelper {
    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    private static let isoFractionalFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateFormat = "MMM d"
        return formatter
    }()

    private static let plainDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let monthLabelFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMM yyyy"
        return formatter
    }()

    static func parseISO(_ string: String?) -> Date? {
        guard let string else { return nil }
        if let d = isoFormatter.date(from: string) { return d }
        if let d = isoFractionalFormatter.date(from: string) { return d }
        return plainDateFormatter.date(from: string)
    }

    static func shortDate(_ string: String) -> String {
        guard let date = parseISO(string) else {
            // Try plain date format
            if let date = plainDateFormatter.date(from: String(string.prefix(10))) {
                return shortDateFormatter.string(from: date)
            }
            return String(string.prefix(10))
        }
        return shortDateFormatter.string(from: date)
    }

    static func startOfMonth(_ date: Date) -> Date {
        let calendar = Calendar.current
        return calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
    }

    static func shiftMonth(_ date: Date, by offset: Int) -> Date {
        let calendar = Calendar.current
        let start = startOfMonth(date)
        return calendar.date(byAdding: .month, value: offset, to: start) ?? start
    }

    static func monthLabel(_ date: Date) -> String {
        monthLabelFormatter.string(from: startOfMonth(date))
    }

    static func monthToken(_ date: Date) -> String {
        let components = Calendar.current.dateComponents([.year, .month], from: startOfMonth(date))
        let year = components.year ?? 1970
        let month = components.month ?? 1
        return String(format: "%04d-%02d", year, month)
    }
}
