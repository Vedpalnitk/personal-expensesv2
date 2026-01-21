//
//  GoalsView.swift
//  SparrowExpenses
//

import SwiftUI

struct GoalsView: View {
    @StateObject private var viewModel = GoalsViewModel()
    @Environment(\.colorScheme) private var colorScheme

    @State private var showingProfile = false
    @State private var showingAddGoal = false
    @State private var selectedCurrency: Currency?
    @State private var statusFilter: GoalStatusFilter = .all
    @State private var typeFilter = "all"
    @State private var expandedGoalId: String?

    private var isDarkMode: Bool { colorScheme == .dark }

    private var accentCyan: Color { DesignTokensV6.Accent.primary(isDarkMode) }

    private var useDummyData: Bool {
        viewModel.errorMessage != nil || viewModel.goals.isEmpty
    }

    private var displayCurrency: Currency {
        if let selectedCurrency {
            return selectedCurrency
        }
        return useDummyData ? .USD : viewModel.primaryCurrency
    }

    private var displayCurrencies: [Currency] {
        if useDummyData {
            return [.USD, .INR]
        }
        return viewModel.preferredCurrencies
    }

    private var displayGoals: [APIGoal] {
        let source = useDummyData ? dummyGoals : viewModel.goals
        return source.filter { $0.currency == displayCurrency }
    }

    private var goalTypeOptions: [String] {
        let types = Set(displayGoals.map(goalType))
        return ["all"] + types.sorted()
    }

    private var filteredGoals: [APIGoal] {
        displayGoals.filter { goal in
            if statusFilter != .all && goal.status != statusFilter.statusValue {
                return false
            }
            if typeFilter != "all" && goalType(goal) != typeFilter {
                return false
            }
            return true
        }
    }

    private var totalTargetAmount: Double {
        displayGoals.reduce(0) { $0 + $1.targetAmount }
    }

    private var totalCurrentAmount: Double {
        displayGoals.reduce(0) { $0 + $1.currentAmount }
    }

    private var achievedCount: Int {
        displayGoals.filter { $0.status == .ACHIEVED }.count
    }

    private var activeCount: Int {
        displayGoals.filter { $0.status == .IN_PROGRESS }.count
    }

    private var upcomingCount: Int {
        displayGoals.filter { $0.status == .NOT_STARTED }.count
    }

    private var averageProgress: Double {
        guard totalTargetAmount > 0 else { return 0 }
        return (totalCurrentAmount / totalTargetAmount) * 100
    }

    var body: some View {
        NavigationStack {
            ZStack {
                V6Background(isDarkMode: isDarkMode)

                if viewModel.isLoading && viewModel.goals.isEmpty && !useDummyData {
                    ProgressView("Loading...")
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            goalsOverviewTile
                            goalsListTile
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                    }
                    .refreshable {
                        await viewModel.loadGoalsData()
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(isDarkMode ? .dark : .light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack {
                        Text("Goals")
                            .font(DesignTokensV6.Typography.h2)
                            .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                        Spacer()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddGoal = true
                    } label: {
                        Text("+ Goal")
                            .font(DesignTokensV6.Typography.label)
                            .foregroundStyle(isDarkMode ? .white : DesignTokensV6.Colors.foregroundLight)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                (isDarkMode ? accentCyan.opacity(0.5) : accentCyan.opacity(0.18)),
                                in: Capsule()
                            )
                            .overlay(
                                Capsule()
                                    .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                            )
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(DesignTokensV6.Typography.title3)
                            .foregroundStyle(accentCyan)
                    }
                }
            }
            .sheet(isPresented: $showingProfile) {
                SettingsView()
            }
            .sheet(isPresented: $showingAddGoal) {
                NavigationStack {
                    AddGoalSheet(
                        isDarkMode: isDarkMode,
                        currencies: displayCurrencies,
                        defaultCurrency: displayCurrency,
                        isSaving: viewModel.isSavingGoal,
                        errorMessage: viewModel.saveErrorMessage
                    ) { name, targetAmount, currency, targetDate, notes in
                        await viewModel.createGoal(
                            name: name,
                            targetAmount: targetAmount,
                            currency: currency,
                            targetDate: targetDate,
                            notes: notes
                        )
                    }
                }
                .presentationDetents([.large])
            }
            .onAppear {
                if selectedCurrency == nil {
                    selectedCurrency = displayCurrencies.first
                }
            }
            .onChange(of: displayCurrencies) { _, newValue in
                guard let first = newValue.first else { return }
                if selectedCurrency == nil || !newValue.contains(selectedCurrency ?? first) {
                    selectedCurrency = first
                }
            }
            .task {
                await viewModel.loadGoalsData()
            }
        }
    }

    private var goalsOverviewTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .aurora) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("GOALS OVERVIEW")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        Text("Funding, progress, and pipeline at a glance")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    currencySwitcher(options: displayCurrencies)
                }

                VStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("OVERALL FUNDING")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        Text(formatCurrency(totalCurrentAmount))
                            .font(DesignTokensV6.Typography.h2)
                            .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                        goalFundingBar(current: totalCurrentAmount, target: max(max(totalTargetAmount, totalCurrentAmount), 1))
                    }
                    .padding(12)
                    .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                    )

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("AVERAGE PROGRESS")
                                .font(DesignTokensV6.Typography.micro)
                                .tracking(2)
                                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                            HStack(spacing: 10) {
                                GoalProgressRing(progress: averageProgress, size: 56, isDarkMode: isDarkMode)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(String(format: "%.0f%%", averageProgress))
                                        .font(DesignTokensV6.Typography.h2)
                                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                                    Text("\(achievedCount) achieved · \(activeCount) active")
                                        .font(DesignTokensV6.Typography.label)
                                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
                        .padding(12)
                        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                        )

                        VStack(alignment: .leading, spacing: 8) {
                            Text("PIPELINE")
                                .font(DesignTokensV6.Typography.micro)
                                .tracking(2)
                                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                            VStack(spacing: 8) {
                                pipelineRow(label: "Upcoming", value: upcomingCount, tone: .muted)
                                pipelineRow(label: "Active", value: activeCount, tone: .accent)
                                pipelineRow(label: "Achieved", value: achievedCount, tone: .positive)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
                        .padding(12)
                        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    private var goalsListTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .midnight) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("GOALS")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        Text("Active goals and milestones")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()
                }

                HStack(spacing: 10) {
                    filterPill(label: "Goal status", selection: $statusFilter, options: GoalStatusFilter.allCases)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    filterPill(label: "Goal type", selection: $typeFilter, options: goalTypeOptions)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if filteredGoals.isEmpty {
                    VStack(spacing: 12) {
                        Text(displayGoals.isEmpty ? "No goals yet" : "No goals match the selected filters")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
                } else {
                    VStack(spacing: 12) {
                        ForEach(filteredGoals, id: \.id) { goal in
                            goalCard(goal)
                        }
                    }
                }
            }
        }
    }

    private func goalCard(_ goal: APIGoal) -> some View {
        let progress = goal.targetAmount > 0 ? (goal.currentAmount / goal.targetAmount) * 100 : 0
        let remaining = max(goal.targetAmount - goal.currentAmount, 0)
        let isExpanded = expandedGoalId == goal.id

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                GoalProgressRing(progress: progress, size: 64, isDarkMode: isDarkMode)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(goal.name)
                                .font(DesignTokensV6.Typography.body)
                                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                            Text(goalType(goal).uppercased())
                                .font(DesignTokensV6.Typography.micro)
                                .tracking(2)
                                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        }

                        Spacer()

                        Button("Edit") {
                        }
                        .font(DesignTokensV6.Typography.micro)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
                    }

                    statusBadge(goal.status)

                    if let notes = goal.notes, !notes.isEmpty {
                        Text(sanitizeNotes(notes))
                            .font(DesignTokensV6.Typography.label)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }
                }
            }

            goalFundingBar(current: goal.currentAmount, target: max(goal.targetAmount, 1))

            if isExpanded {
                VStack(alignment: .leading, spacing: 6) {
                    statRow(label: "Target amount", value: formatCurrency(goal.targetAmount))
                    statRow(label: "Remaining", value: formatCurrency(remaining))
                    if let targetDate = goal.targetDate {
                        statRow(label: "Target date", value: targetDate.formatted(.dateTime.month().day().year()))
                    }
                    statRow(label: "Priority", value: "Standard")
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(12)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) {
                expandedGoalId = isExpanded ? nil : goal.id
            }
        }
    }

    private func sanitizeNotes(_ notes: String) -> String {
        notes.replacingOccurrences(of: "::", with: ":")
    }

    private func pipelineRow(label: String, value: Int, tone: PipelineTone) -> some View {
        HStack {
            Text(label.uppercased())
                .font(DesignTokensV6.Typography.micro)
                .tracking(2)
            Spacer()
            Text("\(value)")
                .font(DesignTokensV6.Typography.body)
        }
        .foregroundStyle(tone.color(isDarkMode))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 14))
    }

    private func statusBadge(_ status: GoalStatus) -> some View {
        Text(status.displayName)
            .font(DesignTokensV6.Typography.micro)
            .tracking(2)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(statusColor(status).opacity(0.2), in: Capsule())
            .foregroundStyle(statusColor(status))
    }

    private func goalFundingBar(current: Double, target: Double) -> some View {
        let safeTarget = max(target, 1)
        let ratio = min(max(current / safeTarget, 0), 1)

        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Saved")
                    .font(DesignTokensV6.Typography.label)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                Spacer()
                Text(formatCurrency(current))
                    .font(DesignTokensV6.Typography.label)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
            }

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(DesignTokensV6.Colors.glassBorder(isDarkMode).opacity(0.4))
                    .frame(height: 6)

                Capsule()
                    .fill(LinearGradient(colors: [DesignTokensV6.Status.positive, accentCyan], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(10, CGFloat(ratio) * 180), height: 6)
            }

            Text("Target · \(formatCurrency(target))")
                .font(DesignTokensV6.Typography.label)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
        }
    }

    private func statRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(DesignTokensV6.Typography.label)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
            Spacer()
            Text(value)
                .font(DesignTokensV6.Typography.label)
                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
        }
    }

    private func filterPill(label: String, selection: Binding<GoalStatusFilter>, options: [GoalStatusFilter]) -> some View {
        HStack(spacing: 8) {
            Text(label.uppercased())
                .font(DesignTokensV6.Typography.micro)
                .tracking(2)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

            Menu {
                ForEach(options, id: \.self) { option in
                    Button(option.label) {
                        selection.wrappedValue = option
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(selection.wrappedValue.label)
                    Image(systemName: "chevron.down")
                }
                .font(DesignTokensV6.Typography.label)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
    }

    private func filterPill(label: String, selection: Binding<String>, options: [String]) -> some View {
        HStack(spacing: 8) {
            Text(label.uppercased())
                .font(DesignTokensV6.Typography.micro)
                .tracking(2)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

            Menu {
                ForEach(options, id: \.self) { option in
                    Button(option == "all" ? "All" : option) {
                        selection.wrappedValue = option
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(selection.wrappedValue == "all" ? "All" : selection.wrappedValue)
                    Image(systemName: "chevron.down")
                }
                .font(DesignTokensV6.Typography.label)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
    }

    private func currencySwitcher(options: [Currency]) -> some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { currency in
                let isSelected = currency == (selectedCurrency ?? options.first)
                Button {
                    selectedCurrency = currency
                } label: {
                    Text(currency.rawValue)
                        .font(DesignTokensV6.Typography.label)
                        .textCase(.uppercase)
                        .tracking(2)
                        .foregroundStyle(isSelected ? DesignTokensV6.Status.positive : DesignTokensV6.Colors.muted(isDarkMode))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            isSelected ? DesignTokensV6.Status.positive.opacity(0.2) : Color.clear,
                            in: Capsule()
                        )
                        .overlay(
                            Capsule()
                                .stroke(isSelected ? DesignTokensV6.Status.positive.opacity(0.7) : Color.clear, lineWidth: 1)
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

    private func statusColor(_ status: GoalStatus) -> Color {
        switch status {
        case .ACHIEVED: return DesignTokensV6.Status.positive
        case .IN_PROGRESS: return accentCyan
        case .NOT_STARTED: return DesignTokensV6.Colors.muted(isDarkMode)
        case .ABANDONED: return DesignTokensV6.Status.negative
        }
    }

    private func goalType(_ goal: APIGoal) -> String {
        if let notes = goal.notes, notes.contains("::") {
            return notes.components(separatedBy: "::").first ?? "General"
        }
        return "General"
    }

    private func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = displayCurrency.symbol
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: amount)) ?? "\(displayCurrency.symbol)\(Int(amount))"
    }

    private var dummyGoals: [APIGoal] {
        [
            APIGoal(
                id: "goal-1",
                name: "Emergency Fund",
                targetAmount: 15000,
                currentAmount: 6000,
                currency: .USD,
                targetDate: Calendar.current.date(byAdding: .month, value: 8, to: Date()),
                status: .IN_PROGRESS,
                notes: "Emergency::Stay liquid",
                createdAt: Date()
            ),
            APIGoal(
                id: "goal-2",
                name: "Home Down Payment",
                targetAmount: 80000,
                currentAmount: 22000,
                currency: .USD,
                targetDate: Calendar.current.date(byAdding: .year, value: 2, to: Date()),
                status: .NOT_STARTED,
                notes: "Housing::Planning",
                createdAt: Date()
            ),
            APIGoal(
                id: "goal-3",
                name: "Investment Portfolio",
                targetAmount: 50000,
                currentAmount: 50000,
                currency: .USD,
                targetDate: nil,
                status: .ACHIEVED,
                notes: "Investment::Target met",
                createdAt: Date()
            )
        ]
    }

    private enum PipelineTone {
        case muted
        case accent
        case positive

        func color(_ isDarkMode: Bool) -> Color {
            switch self {
            case .muted: return DesignTokensV6.Colors.muted(isDarkMode)
            case .accent: return DesignTokensV6.Accent.primary(isDarkMode)
            case .positive: return DesignTokensV6.Status.positive
            }
        }
    }

    private enum GoalStatusFilter: String, CaseIterable {
        case all
        case notStarted
        case inProgress
        case achieved
        case abandoned

        var label: String {
            switch self {
            case .all: return "All"
            case .notStarted: return "Not started"
            case .inProgress: return "In progress"
            case .achieved: return "Achieved"
            case .abandoned: return "Abandoned"
            }
        }

        var statusValue: GoalStatus {
            switch self {
            case .notStarted: return .NOT_STARTED
            case .inProgress: return .IN_PROGRESS
            case .achieved: return .ACHIEVED
            case .abandoned: return .ABANDONED
            case .all: return .NOT_STARTED
            }
        }
    }
}

private struct AddGoalSheet: View {
    @Environment(\.dismiss) private var dismiss

    let isDarkMode: Bool
    let currencies: [Currency]
    let defaultCurrency: Currency
    let isSaving: Bool
    let errorMessage: String?
    let onSave: (String, Double, Currency, Date?, String?) async -> Bool

    @State private var name = ""
    @State private var targetAmount = ""
    @State private var currency: Currency
    @State private var includeTargetDate = false
    @State private var targetDate = Date()
    @State private var notes = ""

    init(
        isDarkMode: Bool,
        currencies: [Currency],
        defaultCurrency: Currency,
        isSaving: Bool,
        errorMessage: String?,
        onSave: @escaping (String, Double, Currency, Date?, String?) async -> Bool
    ) {
        self.isDarkMode = isDarkMode
        self.currencies = currencies.isEmpty ? [defaultCurrency] : currencies
        self.defaultCurrency = defaultCurrency
        self.isSaving = isSaving
        self.errorMessage = errorMessage
        self.onSave = onSave
        _currency = State(initialValue: defaultCurrency)
    }

    private var parsedAmount: Double? {
        let trimmed = targetAmount.replacingOccurrences(of: ",", with: "")
        return Double(trimmed)
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedAmount != nil
    }

    private var accentCyan: Color { DesignTokensV6.Accent.primary(isDarkMode) }

    var body: some View {
        ZStack {
            V6Background(isDarkMode: isDarkMode)

            ScrollView {
                VStack(spacing: 16) {
                    GlassPanelV6(isDarkMode: isDarkMode, variant: .aurora) {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Create a goal aligned to your targets.")
                                .font(DesignTokensV6.Typography.bodySmall)
                                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                            VStack(alignment: .leading, spacing: 12) {
                                fieldLabel("Goal name")
                                TextField("e.g., Emergency Fund", text: $name)
                                    .textInputAutocapitalization(.words)
                                    .padding(12)
                                    .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 14))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                                    )
                                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                            }

                            VStack(alignment: .leading, spacing: 12) {
                                fieldLabel("Target amount")
                                TextField("0", text: $targetAmount)
                                    .keyboardType(.decimalPad)
                                    .padding(12)
                                    .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 14))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                                    )
                                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                            }

                            VStack(alignment: .leading, spacing: 12) {
                                fieldLabel("Currency")
                                Picker("Currency", selection: $currency) {
                                    ForEach(currencies, id: \.self) { currency in
                                        Text(currency.rawValue).tag(currency)
                                    }
                                }
                                .pickerStyle(.menu)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 14))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                                )
                                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                            }

                            VStack(alignment: .leading, spacing: 12) {
                                Toggle(isOn: $includeTargetDate) {
                                    Text("Add target date")
                                        .font(DesignTokensV6.Typography.body)
                                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                                }
                                .tint(accentCyan)

                                if includeTargetDate {
                                    DatePicker("Target date", selection: $targetDate, displayedComponents: .date)
                                        .datePickerStyle(.graphical)
                                        .tint(accentCyan)
                                        .padding(12)
                                        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 14))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14)
                                                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                                        )
                                }
                            }

                            VStack(alignment: .leading, spacing: 12) {
                                fieldLabel("Notes (optional)")
                                TextEditor(text: $notes)
                                    .frame(minHeight: 120)
                                    .scrollContentBackground(.hidden)
                                    .padding(8)
                                    .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 14))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                                    )
                                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                            }

                            if let errorMessage {
                                Text(errorMessage)
                                    .font(DesignTokensV6.Typography.bodySmall)
                                    .foregroundStyle(DesignTokensV6.Status.negative)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 12)
                }
            }
        }
        .navigationTitle("Add Goal")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    guard let amount = parsedAmount else { return }
                    Task {
                        let success = await onSave(
                            name.trimmingCharacters(in: .whitespacesAndNewlines),
                            amount,
                            currency,
                            includeTargetDate ? targetDate : nil,
                            notes.isEmpty ? nil : notes
                        )
                        if success {
                            dismiss()
                        }
                    }
                } label: {
                    if isSaving {
                        ProgressView()
                            .tint(DesignTokensV6.Colors.foreground(isDarkMode))
                    } else {
                        Text("Save")
                    }
                }
                .disabled(!canSave || isSaving)
            }
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(DesignTokensV6.Typography.micro)
            .tracking(2)
            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
    }
}

private struct GoalProgressRing: View {
    let progress: Double
    let size: CGFloat
    let isDarkMode: Bool

    var body: some View {
        let clamped = max(0, min(progress, 100))
        let lineWidth = max(6, size * 0.14)

        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: clamped / 100)
                .stroke(
                    LinearGradient(
                        colors: [DesignTokensV6.Status.positive, DesignTokensV6.Accent.primary(isDarkMode)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            Text("\(Int(clamped))%")
                .font(DesignTokensV6.Typography.custom(size: max(12, size * 0.24), weight: .light))
                .foregroundStyle(isDarkMode ? .white : DesignTokensV6.Colors.foregroundLight)
        }
        .frame(width: size, height: size)
    }
}

#Preview {
    GoalsView()
}
