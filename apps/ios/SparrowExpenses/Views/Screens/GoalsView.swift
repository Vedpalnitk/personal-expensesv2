//
//  GoalsView.swift
//  SparrowExpenses
//

import SwiftUI

struct GoalsView: View {
    @StateObject private var viewModel = GoalsViewModel()
    @Environment(\.colorScheme) private var colorScheme

    @State private var showingProfile = false
    @State private var selectedCurrency: Currency?
    @State private var statusFilter: GoalStatusFilter = .all
    @State private var typeFilter = "all"

    private var isDarkMode: Bool { colorScheme == .dark }

    private var accentCyan: Color { DesignTokensV5.Colors.info }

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
                v5Background

                if viewModel.isLoading && viewModel.goals.isEmpty && !useDummyData {
                    ProgressView("Loading...")
                        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            goalsOverviewTile
                            goalsListTile
                        }
                        .padding()
                    }
                    .refreshable {
                        await viewModel.loadGoalsData()
                    }
                }
            }
            .navigationTitle("Goals")
            .toolbarColorScheme(isDarkMode ? .dark : .light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.title3)
                            .foregroundStyle(accentCyan)
                    }
                }
            }
            .sheet(isPresented: $showingProfile) {
                SettingsView()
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
        LayeredTileV5(variant: .aurora, depth: .level3, isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("GOALS OVERVIEW")
                            .font(DesignTokensV5.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        Text("Funding, progress, and pipeline at a glance")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    currencySwitcher(options: displayCurrencies)
                }

                VStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("OVERALL FUNDING")
                            .font(DesignTokensV5.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        Text(formatCurrency(totalCurrentAmount))
                            .font(DesignTokensV5.Typography.h2)
                            .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                        goalFundingBar(current: totalCurrentAmount, target: max(max(totalTargetAmount, totalCurrentAmount), 1))
                    }
                    .padding(12)
                    .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        Text("AVERAGE PROGRESS")
                            .font(DesignTokensV5.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        HStack(spacing: 12) {
                            GoalProgressRing(progress: averageProgress, size: 72)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(String(format: "%.0f%%", averageProgress))
                                    .font(DesignTokensV5.Typography.h2)
                                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                                Text("\(achievedCount) achieved · \(activeCount) in progress")
                                    .font(DesignTokensV5.Typography.labelSmall)
                                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                            }
                        }
                    }
                    .padding(12)
                    .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        Text("PIPELINE")
                            .font(DesignTokensV5.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        VStack(spacing: 8) {
                            pipelineRow(label: "Upcoming", value: upcomingCount, tone: .muted)
                            pipelineRow(label: "Active", value: activeCount, tone: .accent)
                            pipelineRow(label: "Achieved", value: achievedCount, tone: .positive)
                        }
                    }
                    .padding(12)
                    .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
                    )
                }
            }
        }
    }

    private var goalsListTile: some View {
        LayeredTileV5(variant: .midnight, depth: .level3, isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("GOALS")
                            .font(DesignTokensV5.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        Text("Active goals and milestones")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    Button {
                    } label: {
                        Text("Add goal")
                            .font(DesignTokensV5.Typography.labelSmall)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
                    }
                }

                VStack(spacing: 10) {
                    filterPill(label: "Goal status", selection: $statusFilter, options: GoalStatusFilter.allCases)
                    filterPill(label: "Goal type", selection: $typeFilter, options: goalTypeOptions)
                }

                if filteredGoals.isEmpty {
                    VStack(spacing: 12) {
                        Text(displayGoals.isEmpty ? "No goals yet" : "No goals match the selected filters")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        if displayGoals.isEmpty {
                            Button {
                            } label: {
                                Text("Add goal")
                                    .font(DesignTokensV5.Typography.labelSmall)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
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

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                GoalProgressRing(progress: progress, size: 64)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(goal.name)
                                .font(DesignTokensV5.Typography.body)
                                .fontWeight(.semibold)
                                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                            Text(goalType(goal).uppercased())
                                .font(DesignTokensV5.Typography.micro)
                                .tracking(2)
                                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        }

                        Spacer()

                        Button("Edit") {
                        }
                        .font(DesignTokensV5.Typography.micro)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
                    }

                    statusBadge(goal.status)

                    if let notes = goal.notes, !notes.isEmpty {
                        Text(notes)
                            .font(DesignTokensV5.Typography.labelSmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }
                }
            }

            goalFundingBar(current: goal.currentAmount, target: max(goal.targetAmount, 1))

            VStack(alignment: .leading, spacing: 6) {
                statRow(label: "Target amount", value: formatCurrency(goal.targetAmount))
                statRow(label: "Remaining", value: formatCurrency(remaining))
                if let targetDate = goal.targetDate {
                    statRow(label: "Target date", value: targetDate.formatted(.dateTime.month().day().year()))
                }
                statRow(label: "Priority", value: "Standard")
            }
        }
        .padding(12)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func pipelineRow(label: String, value: Int, tone: PipelineTone) -> some View {
        HStack {
            Text(label.uppercased())
                .font(DesignTokensV5.Typography.micro)
                .tracking(2)
            Spacer()
            Text("\(value)")
                .font(DesignTokensV5.Typography.body)
                .fontWeight(.semibold)
        }
        .foregroundStyle(tone.color(isDarkMode))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 14))
    }

    private func statusBadge(_ status: GoalStatus) -> some View {
        Text(status.displayName)
            .font(DesignTokensV5.Typography.micro)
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
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                Spacer()
                Text(formatCurrency(current))
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
            }

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(DesignTokensV5.Colors.cardBorder(isDarkMode).opacity(0.4))
                    .frame(height: 6)

                Capsule()
                    .fill(LinearGradient(colors: [DesignTokensV5.Colors.positive, DesignTokensV5.Colors.info], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(10, CGFloat(ratio) * 180), height: 6)
            }

            Text("Target · \(formatCurrency(target))")
                .font(DesignTokensV5.Typography.labelSmall)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
        }
    }

    private func statRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(DesignTokensV5.Typography.labelSmall)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            Spacer()
            Text(value)
                .font(DesignTokensV5.Typography.labelSmall)
                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
        }
    }

    private func filterPill(label: String, selection: Binding<GoalStatusFilter>, options: [GoalStatusFilter]) -> some View {
        HStack(spacing: 8) {
            Text(label.uppercased())
                .font(DesignTokensV5.Typography.micro)
                .tracking(2)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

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
                .font(DesignTokensV5.Typography.labelSmall)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
    }

    private func filterPill(label: String, selection: Binding<String>, options: [String]) -> some View {
        HStack(spacing: 8) {
            Text(label.uppercased())
                .font(DesignTokensV5.Typography.micro)
                .tracking(2)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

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
                .font(DesignTokensV5.Typography.labelSmall)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
    }

    private func currencySwitcher(options: [Currency]) -> some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { currency in
                let isSelected = currency == (selectedCurrency ?? options.first)
                Button {
                    selectedCurrency = currency
                } label: {
                    Text(currency.rawValue)
                        .font(.system(size: 10, weight: .semibold))
                        .textCase(.uppercase)
                        .tracking(2)
                        .foregroundStyle(isSelected ? DesignTokensV5.Colors.positive : DesignTokensV5.Colors.muted(isDarkMode))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            isSelected ? DesignTokensV5.Colors.positive.opacity(0.2) : Color.clear,
                            in: Capsule()
                        )
                        .overlay(
                            Capsule()
                                .stroke(isSelected ? DesignTokensV5.Colors.positive.opacity(0.7) : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
        .overlay(
            Capsule()
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func statusColor(_ status: GoalStatus) -> Color {
        switch status {
        case .ACHIEVED: return DesignTokensV5.Colors.positive
        case .IN_PROGRESS: return DesignTokensV5.Colors.info
        case .NOT_STARTED: return DesignTokensV5.Colors.muted(isDarkMode)
        case .ABANDONED: return DesignTokensV5.Colors.negative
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

    private var v5Background: some View {
        ZStack {
            DesignTokensV5.Colors.backgroundGradient(isDarkMode)
                .ignoresSafeArea()

            GeometryReader { geo in
                if isDarkMode {
                    StarsBackgroundV5()
                        .opacity(0.6)
                } else {
                    Circle()
                        .fill(accentCyan.opacity(0.12))
                        .frame(width: 260, height: 260)
                        .blur(radius: 70)
                        .offset(x: geo.size.width * 0.6, y: geo.size.height * 0.2)

                    Circle()
                        .fill(DesignTokensV5.Colors.secondary.opacity(0.1))
                        .frame(width: 200, height: 200)
                        .blur(radius: 50)
                        .offset(x: -30, y: geo.size.height * 0.55)
                }
            }
            .ignoresSafeArea()
        }
    }

    private enum PipelineTone {
        case muted
        case accent
        case positive

        func color(_ isDarkMode: Bool) -> Color {
            switch self {
            case .muted: return DesignTokensV5.Colors.muted(isDarkMode)
            case .accent: return DesignTokensV5.Colors.info
            case .positive: return DesignTokensV5.Colors.positive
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

private struct GoalProgressRing: View {
    let progress: Double
    let size: CGFloat

    var body: some View {
        let clamped = max(0, min(progress, 100))
        let lineWidth = max(6, size * 0.14)

        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: clamped / 100)
                .stroke(
                    LinearGradient(colors: [DesignTokensV5.Colors.positive, DesignTokensV5.Colors.info], startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            Text("\(Int(clamped))%")
                .font(.system(size: max(12, size * 0.24), weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

#Preview {
    GoalsView()
}
