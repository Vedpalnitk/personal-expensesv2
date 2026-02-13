//
//  BudgetView.swift
//  SparrowExpenses
//

import SwiftUI

struct BudgetView: View {
    @StateObject private var viewModel = ExpensesViewModel()
    @Environment(\.colorScheme) private var colorScheme

    @State private var showingProfile = false
    @State private var showingAddBudget = false
    @State private var selectedCurrency: Currency?
    @State private var chartGroupFilter: ChartGroupFilter = .all

    private var isDarkMode: Bool { colorScheme == .dark }

    private var accentCyan: Color { DesignTokensV6.Accent.primary(isDarkMode) }
    private var accentRose: Color { Color(hex: "EC4899") ?? .pink }

    private var useDummyData: Bool {
        viewModel.errorMessage != nil || viewModel.expenses.isEmpty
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

    private var displayExpenses: [APIExpense] {
        let source = useDummyData ? dummyExpenses : viewModel.expenses
        return source.filter { $0.currency == displayCurrency }
    }

    private var expenseCategories: [APIExpenseCategory] {
        useDummyData ? dummyExpenseCategories : viewModel.expenseCategories
    }

    private var categoryGroupByName: [String: String] {
        var mapping: [String: String] = [:]
        expenseCategories.forEach { category in
            let group = category.groupName ?? "Other"
            mapping[category.name] = group
        }
        return mapping
    }

    private var budgetMonthKey: String {
        monthKey(Date())
    }

    private var budgets: [APIBudget] {
        useDummyData ? dummyBudgets : viewModel.budgets
    }

    private var budgetGroups: [String] {
        if useDummyData {
            return ["Essentials", "Lifestyle", "Family", "Finance"]
        }
        if !viewModel.categoryGroups.isEmpty {
            return viewModel.categoryGroups.map { $0.name }.sorted()
        }
        let groups = Set(expenseCategories.compactMap { $0.groupName })
        return groups.isEmpty ? ["Other"] : groups.sorted()
    }

    private var spentForBudgetMonth: Double {
        displayExpenses.reduce(0) { sum, expense in
            if monthKey(expense.date) != budgetMonthKey { return sum }
            return sum + expense.amount
        }
    }

    private var budgetTotalForMonth: Double {
        budgets
            .filter { $0.currency == displayCurrency }
            .filter { budget in
                let key = String(format: "%04d-%02d", budget.year, budget.month)
                return key == budgetMonthKey
            }
            .reduce(0) { $0 + $1.amount }
    }

    private var budgetRemaining: Double {
        budgetTotalForMonth - spentForBudgetMonth
    }

    private var budgetProgress: Double {
        guard budgetTotalForMonth > 0 else { return 0 }
        return min(100, (spentForBudgetMonth / budgetTotalForMonth) * 100)
    }

    // MARK: - Recurring commitments

    private var recurringExpenses: [APIExpense] {
        let source = useDummyData ? dummyRecurringExpenses : viewModel.expenses
        return source.filter { expense in
            guard let recurrence = expense.recurrence, recurrence != .NONE else { return false }
            return expense.currency == displayCurrency
        }
    }

    private var recurringCommitments: [RecurringCommitment] {
        var seen = Set<String>()
        var result: [RecurringCommitment] = []
        for expense in recurringExpenses {
            let commitment = RecurringCommitment(from: expense)
            if seen.insert(commitment.groupKey).inserted {
                result.append(commitment)
            }
        }
        return result.sorted { $0.monthlyEquivalent > $1.monthlyEquivalent }
    }

    private var totalMonthlyCommitment: Double {
        recurringCommitments.reduce(0) { $0 + $1.monthlyEquivalent }
    }

    private var groupedBudgetRows: [BudgetGroupRow] {
        let budgetMap = budgets.reduce(into: [String: Double]()) { result, budget in
            let group = budget.categoryGroupName ?? "Other"
            result[group, default: 0] += budget.amount
        }
        let spentMap = displayExpenses.reduce(into: [String: Double]()) { result, expense in
            guard monthKey(expense.date) == budgetMonthKey else { return }
            let group = categoryGroupByName[expense.category ?? ""] ?? "Other"
            result[group, default: 0] += expense.amount
        }
        let rows = budgetGroups.map { group in
            BudgetGroupRow(
                id: group,
                group: group,
                budget: budgetMap[group] ?? 0,
                spent: spentMap[group] ?? 0
            )
        }
        let visible = rows.filter { $0.budget > 0 || $0.spent > 0 }
        let sorted = visible.sorted { $0.spent > $1.spent }
        if chartGroupFilter == .top3 {
            return Array(sorted.prefix(3))
        }
        return sorted
    }

    var body: some View {
        NavigationStack {
            ZStack {
                V6Background(isDarkMode: isDarkMode)

                if viewModel.isLoading && viewModel.expenses.isEmpty && !useDummyData {
                    ProgressView("Loading...")
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            recurringCommitmentsTile
                            budgetOverviewTile
                            budgetBreakdownTile
                        }
                        .padding()
                    }
                    .refreshable {
                        await viewModel.loadExpensesData()
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(isDarkMode ? .dark : .light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack {
                        Text("Budget")
                            .font(DesignTokensV6.Typography.h2)
                            .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                        Spacer()
                    }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        showingAddBudget = true
                    } label: {
                        Text("+ Budget")
                            .font(DesignTokensV6.Typography.label)
                            .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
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

                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(DesignTokensV6.Typography.title3)
                            .foregroundStyle(accentCyan)
                    }
                }
            }
            .sheet(isPresented: $showingAddBudget) {
                AddBudgetView()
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
                await viewModel.loadExpensesData()
            }
        }
    }

    private var budgetOverviewTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .cobalt) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("BUDGET OVERVIEW")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        Text("Monthly allocation snapshot")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            currencySwitcher(options: displayCurrencies)
                            actionPill(title: "+ Budget", icon: "target")
                        }
                    }
                }

                budgetCashflowSummary

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    budgetStatCard(
                        label: "Total budget",
                        value: formatCurrency(budgetTotalForMonth),
                        accent: accentCyan,
                        icon: "target"
                    )
                    budgetStatCard(
                        label: "Spent so far",
                        value: formatCurrency(spentForBudgetMonth),
                        accent: DesignTokensV6.Status.negative,
                        icon: "arrow.down"
                    )
                    budgetStatCard(
                        label: budgetRemaining >= 0 ? "Remaining" : "Over",
                        value: formatCurrency(abs(budgetRemaining)),
                        accent: budgetRemaining >= 0 ? DesignTokensV6.Status.positive : DesignTokensV6.Status.negative,
                        icon: "chart.bar"
                    )
                    budgetStatCard(
                        label: "Progress",
                        value: budgetTotalForMonth > 0 ? "\(Int(budgetProgress))% used" : "Set budgets",
                        accent: DesignTokensV6.Colors.glassBorder(isDarkMode),
                        icon: "gauge"
                    )
                }
            }
        }
    }

    private var budgetBreakdownTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .graphite) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("BUDGET CATEGORY BREAKDOWN")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        Text("Budget vs spend by group")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    Menu {
                        Button("All") { chartGroupFilter = .all }
                        Button("Top 3") { chartGroupFilter = .top3 }
                    } label: {
                        HStack(spacing: 6) {
                            Text(chartGroupFilter == .all ? "All" : "Top 3")
                            Image(systemName: "chevron.down")
                        }
                        .font(DesignTokensV6.Typography.label)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
                    }
                }

                if groupedBudgetRows.isEmpty {
                    Text("No budgets or spend for this month.")
                        .font(DesignTokensV6.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                } else {
                    VStack(spacing: 12) {
                        ForEach(groupedBudgetRows) { row in
                            budgetGroupRow(row)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Recurring Commitments Tile

    private var recurringCommitmentsTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .cobalt) {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("RECURRING COMMITMENTS")
                        .font(DesignTokensV6.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    Text("Fixed monthly obligations")
                        .font(DesignTokensV6.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                }

                // Summary card
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TOTAL MONTHLY")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        Text(formatCurrency(totalMonthlyCommitment))
                            .font(DesignTokensV6.Typography.h2)
                            .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                        Text("\(recurringCommitments.count) recurring \(recurringCommitments.count == 1 ? "item" : "items")")
                            .font(DesignTokensV6.Typography.label)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    Circle()
                        .fill(accentCyan.opacity(0.2))
                        .frame(width: 44, height: 44)
                        .overlay {
                            Image(systemName: "repeat")
                                .font(DesignTokensV6.Typography.custom(size: 18, weight: .light))
                                .foregroundStyle(accentCyan)
                        }
                }
                .padding(12)
                .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                )

                // Commitment rows
                if recurringCommitments.isEmpty {
                    Text("No recurring expenses found.")
                        .font(DesignTokensV6.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
                } else {
                    VStack(spacing: 8) {
                        ForEach(recurringCommitments) { commitment in
                            recurringCommitmentRow(commitment)
                        }
                    }
                }
            }
        }
    }

    private func recurringCommitmentRow(_ commitment: RecurringCommitment) -> some View {
        HStack(spacing: 12) {
            // Frequency dot
            Circle()
                .fill(recurrenceColor(commitment.recurrence))
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 2) {
                Text(commitment.description)
                    .font(DesignTokensV6.Typography.body)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                    .lineLimit(1)
                HStack(spacing: 6) {
                    if let category = commitment.category {
                        Text(category)
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(1)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }
                    Text(commitment.recurrence.displayName)
                        .font(DesignTokensV6.Typography.micro)
                        .tracking(1)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(recurrenceColor(commitment.recurrence).opacity(0.15), in: Capsule())
                        .foregroundStyle(recurrenceColor(commitment.recurrence))
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(formatCurrency(commitment.amount))
                    .font(DesignTokensV6.Typography.body)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                if commitment.recurrence != .MONTHLY {
                    Text("\(formatCurrency(commitment.monthlyEquivalent))/mo")
                        .font(DesignTokensV6.Typography.label)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                }
            }
        }
        .padding(12)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func recurrenceColor(_ recurrence: Recurrence) -> Color {
        switch recurrence {
        case .WEEKLY: return Color(hex: "F59E0B") ?? .orange
        case .MONTHLY: return accentCyan
        case .QUARTERLY: return Color(hex: "8B5CF6") ?? .purple
        case .YEARLY: return Color(hex: "EC4899") ?? .pink
        case .NONE: return DesignTokensV6.Colors.muted(isDarkMode)
        }
    }

    private var budgetCashflowSummary: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("BUDGET CASHFLOW")
                        .font(DesignTokensV6.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    Text(formatCurrency(spentForBudgetMonth))
                        .font(DesignTokensV6.Typography.body)
                        .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                    Text(budgetTotalForMonth > 0
                         ? "of \(formatCurrency(budgetTotalForMonth)) budget · \(Int(budgetProgress))% used"
                         : "Set budgets to track monthly cashflow")
                        .font(DesignTokensV6.Typography.label)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                }

                Spacer()

                if budgetTotalForMonth > 0 {
                    Text("\(budgetRemaining >= 0 ? "Remaining" : "Over") \(formatCurrency(abs(budgetRemaining)))")
                        .font(DesignTokensV6.Typography.label)
                        .foregroundStyle(budgetRemaining >= 0 ? accentCyan : DesignTokensV6.Status.negative)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
                }
            }

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(DesignTokensV6.Colors.glassBorder(isDarkMode).opacity(0.4))
                    .frame(height: 6)

                Capsule()
                    .fill(LinearGradient(colors: [accentCyan, accentRose], startPoint: .leading, endPoint: .trailing))
                    .frame(width: budgetTotalForMonth > 0 ? max(6, CGFloat(budgetProgress / 100) * 240) : 30, height: 6)
            }
        }
        .padding(12)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func budgetGroupRow(_ row: BudgetGroupRow) -> some View {
        let maxValue = max(row.budget, row.spent, 1)
        let budgetWidth = row.budget / maxValue
        let spentWidth = row.spent / maxValue

        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(row.group)
                    .font(DesignTokensV6.Typography.bodySmall)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                Spacer()
                Text("\(formatCurrency(row.spent)) spent")
                    .font(DesignTokensV6.Typography.label)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
            }

            budgetBar(label: "Budget", value: row.budget, progress: budgetWidth, color: accentCyan)
            budgetBar(label: "Spent", value: row.spent, progress: spentWidth, color: accentRose)
        }
        .padding(12)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func budgetBar(label: String, value: Double, progress: Double, color: Color) -> some View {
        HStack(spacing: 8) {
            Text(label.uppercased())
                .font(DesignTokensV6.Typography.micro)
                .tracking(2)
                .frame(width: 62, alignment: .leading)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(DesignTokensV6.Colors.glassBorder(isDarkMode).opacity(0.4))
                    .frame(height: 6)
                Capsule()
                    .fill(color.opacity(0.7))
                    .frame(width: max(10, CGFloat(progress) * 140), height: 6)
            }

            Spacer()

            Text(formatCurrency(value))
                .font(DesignTokensV6.Typography.label)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
        }
    }

    private func budgetStatCard(label: String, value: String, accent: Color, icon: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(label.uppercased())
                    .font(DesignTokensV6.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                Text(value)
                    .font(DesignTokensV6.Typography.body)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                    .lineLimit(2)
            }

            Spacer()

            Circle()
                .fill(accent.opacity(0.2))
                .frame(width: 36, height: 36)
                .overlay {
                    Image(systemName: icon)
                        .font(DesignTokensV6.Typography.custom(size: 16, weight: .light))
                        .foregroundStyle(accent)
                }
        }
        .padding(12)
        .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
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

    private func actionPill(title: String, icon: String) -> some View {
        Button {
            showingAddBudget = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(DesignTokensV6.Typography.custom(size: 12, weight: .light))
                Text(title)
                    .font(DesignTokensV6.Typography.label)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func formatCurrency(_ amount: Double) -> String {
        formatCurrency(amount, currency: displayCurrency)
    }

    private func formatCurrency(_ amount: Double, currency: Currency) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = currency.symbol
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: amount)) ?? "\(currency.symbol)\(Int(amount))"
    }

    private func monthKey(_ date: Date) -> String {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        return String(format: "%04d-%02d", year, month)
    }

    private var dummyExpenses: [APIExpense] {
        [
            APIExpense(
                id: "exp-1",
                description: "Grocery run",
                amount: 245.50,
                currency: .USD,
                date: Date().addingTimeInterval(-86400 * 2),
                category: "Groceries",
                accountId: "acct-1",
                accountName: "Chase Checking",
                notes: "Weekly haul",
                recurrence: .NONE,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            ),
            APIExpense(
                id: "exp-2",
                description: "Ride share",
                amount: 38.20,
                currency: .USD,
                date: Date().addingTimeInterval(-86400 * 5),
                category: "Transport",
                accountId: "acct-1",
                accountName: "Chase Checking",
                notes: nil,
                recurrence: .NONE,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            ),
            APIExpense(
                id: "exp-3",
                description: "Streaming subscription",
                amount: 15.99,
                currency: .USD,
                date: Date().addingTimeInterval(-86400 * 12),
                category: "Entertainment",
                accountId: "acct-2",
                accountName: "Primary Savings",
                notes: nil,
                recurrence: .NONE,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            ),
            APIExpense(
                id: "exp-4",
                description: "Dinner with friends",
                amount: 82.75,
                currency: .USD,
                date: Date().addingTimeInterval(-86400 * 20),
                category: "Dining",
                accountId: "acct-1",
                accountName: "Chase Checking",
                notes: nil,
                recurrence: .NONE,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            )
        ]
    }

    private var dummyExpenseCategories: [APIExpenseCategory] {
        [
            APIExpenseCategory(id: "cat-1", name: "Groceries", icon: nil, color: nil, groupId: "grp-1", groupName: "Essentials"),
            APIExpenseCategory(id: "cat-2", name: "Dining", icon: nil, color: nil, groupId: "grp-2", groupName: "Lifestyle"),
            APIExpenseCategory(id: "cat-3", name: "Transport", icon: nil, color: nil, groupId: "grp-1", groupName: "Essentials"),
            APIExpenseCategory(id: "cat-4", name: "Entertainment", icon: nil, color: nil, groupId: "grp-2", groupName: "Lifestyle")
        ]
    }

    private var dummyRecurringExpenses: [APIExpense] {
        [
            APIExpense(
                id: "rec-1",
                description: "Rent",
                amount: 1950,
                currency: .USD,
                date: Date(),
                category: "Housing",
                accountId: "acct-1",
                accountName: "Chase Checking",
                notes: nil,
                recurrence: .MONTHLY,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            ),
            APIExpense(
                id: "rec-2",
                description: "Netflix",
                amount: 15.99,
                currency: .USD,
                date: Date(),
                category: "Entertainment",
                accountId: "acct-1",
                accountName: "Chase Checking",
                notes: nil,
                recurrence: .MONTHLY,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            ),
            APIExpense(
                id: "rec-3",
                description: "Gym Membership",
                amount: 49.99,
                currency: .USD,
                date: Date(),
                category: "Health",
                accountId: "acct-1",
                accountName: "Chase Checking",
                notes: nil,
                recurrence: .MONTHLY,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            ),
            APIExpense(
                id: "rec-4",
                description: "Car Insurance",
                amount: 480,
                currency: .USD,
                date: Date(),
                category: "Insurance",
                accountId: "acct-1",
                accountName: "Chase Checking",
                notes: nil,
                recurrence: .QUARTERLY,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            ),
            APIExpense(
                id: "rec-5",
                description: "Spotify",
                amount: 16.99,
                currency: .USD,
                date: Date(),
                category: "Entertainment",
                accountId: "acct-1",
                accountName: "Chase Checking",
                notes: nil,
                recurrence: .MONTHLY,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            )
        ]
    }

    private var dummyBudgets: [APIBudget] {
        [
            APIBudget(
                id: "budget-1",
                categoryGroupId: "grp-1",
                categoryGroupName: "Essentials",
                amount: 1200,
                currency: .USD,
                month: Calendar.current.component(.month, from: Date()),
                year: Calendar.current.component(.year, from: Date()),
                spent: 680
            ),
            APIBudget(
                id: "budget-2",
                categoryGroupId: "grp-2",
                categoryGroupName: "Lifestyle",
                amount: 600,
                currency: .USD,
                month: Calendar.current.component(.month, from: Date()),
                year: Calendar.current.component(.year, from: Date()),
                spent: 240
            )
        ]
    }

    private enum ChartGroupFilter {
        case all
        case top3
    }

    private struct BudgetGroupRow: Identifiable {
        let id: String
        let group: String
        let budget: Double
        let spent: Double
    }
}

#Preview {
    BudgetView()
}
