//
//  ExpensesView.swift
//  SparrowExpenses
//

import SwiftUI
import Charts

struct ExpensesView: View {
    @StateObject private var viewModel = ExpensesViewModel()
    @Environment(\.colorScheme) private var colorScheme

    @State private var showingAddExpense = false
    @State private var showingProfile = false
    @State private var selectedCurrency: Currency?
    @State private var selectedMonthFilter = "all"
    @State private var selectedCategoryFilter = "all"
    @State private var selectedAccountFilter = "all"
    @State private var chartGroupFilter: ChartGroupFilter = .all
    @State private var searchText = ""

    private var isDarkMode: Bool { colorScheme == .dark }

    private var accentCyan: Color { DesignTokensV5.Colors.info }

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

    private var accounts: [APIAccount] {
        useDummyData ? dummyAccounts : viewModel.accounts
    }

    private var categoryGroupByName: [String: String] {
        var mapping: [String: String] = [:]
        expenseCategories.forEach { category in
            let group = category.groupName ?? "Other"
            mapping[category.name] = group
        }
        return mapping
    }

    private var totalSpend: Double {
        displayExpenses.reduce(0) { $0 + $1.amount }
    }

    private var avgTicket: Double {
        displayExpenses.isEmpty ? 0 : totalSpend / Double(displayExpenses.count)
    }

    private var lastExpense: APIExpense? {
        displayExpenses.sorted { $0.date > $1.date }.first
    }

    private var topSubGroup: String {
        let totals = displayExpenses.reduce(into: [String: Double]()) { result, expense in
            let group = categoryGroupByName[expense.category ?? ""] ?? "Other"
            result[group, default: 0] += expense.amount
        }
        let sorted = totals.sorted { $0.value > $1.value }
        return sorted.first?.key ?? "—"
    }

    private var monthOptions: [(value: String, label: String)] {
        var options: [String: String] = [:]
        displayExpenses.forEach { expense in
            let key = monthKey(expense.date)
            if options[key] == nil {
                options[key] = monthLabel(expense.date)
            }
        }
        let sorted = options.sorted { $0.key > $1.key }
        return [("all", "All months")] + sorted.map { ($0.key, $0.value) }
    }

    private var categoryOptions: [String] {
        let names = Set(displayExpenses.compactMap { $0.category })
        return ["all"] + names.sorted()
    }

    private var accountOptions: [(value: String, label: String)] {
        var names = Set<String>()
        var hasUnassigned = false
        displayExpenses.forEach { expense in
            if let name = expense.accountName, !name.isEmpty {
                names.insert(name)
            } else {
                hasUnassigned = true
            }
        }
        let sorted = names.sorted()
        var options: [(String, String)] = [("all", "All accounts")]
        if hasUnassigned {
            options.append(("unassigned", "Unassigned"))
        }
        options.append(contentsOf: sorted.map { ($0, $0) })
        return options
    }

    private var filteredExpenses: [APIExpense] {
        displayExpenses.filter { expense in
            if selectedMonthFilter != "all" && monthKey(expense.date) != selectedMonthFilter {
                return false
            }
            if selectedCategoryFilter != "all" && expense.category != selectedCategoryFilter {
                return false
            }
            if selectedAccountFilter != "all" {
                let name = expense.accountName ?? ""
                if selectedAccountFilter == "unassigned" {
                    if !name.isEmpty {
                        return false
                    }
                } else if name != selectedAccountFilter {
                    return false
                }
            }
            if searchText.isEmpty {
                return true
            }
            let term = searchText.lowercased()
            return expense.description.lowercased().contains(term) ||
                (expense.category ?? "").lowercased().contains(term) ||
                (expense.notes ?? "").lowercased().contains(term)
        }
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
                v5Background

                if viewModel.isLoading && viewModel.expenses.isEmpty && !useDummyData {
                    ProgressView("Loading...")
                        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            expensesOverviewTile
                            expenseCategoryBreakdownTile
                            expensesLedgerTile
                        }
                        .padding()
                    }
                    .refreshable {
                        await viewModel.loadExpensesData()
                    }
                }
            }
            .navigationTitle("Expenses")
            .toolbarColorScheme(isDarkMode ? .dark : .light, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        showingAddExpense = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(accentCyan)
                    }

                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.title3)
                            .foregroundStyle(accentCyan)
                    }
                }
            }
            .sheet(isPresented: $showingAddExpense) {
                AddExpenseView()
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

    private var expensesOverviewTile: some View {
        LayeredTileV5(variant: .sunset, depth: .level3, isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("EXPENSES OVERVIEW")
                            .font(DesignTokensV5.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        Text("Personal spending snapshot")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            currencySwitcher(options: displayCurrencies)
                            actionPill(title: "Budget", icon: "target")
                            actionPill(title: "+ Expense", icon: "sparkles")
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    expenseStatCard(
                        label: "Total spend",
                        value: formatCurrency(totalSpend),
                        accent: DesignTokensV5.Colors.negative
                    )
                    expenseStatCard(
                        label: "Top sub-group",
                        value: topSubGroup,
                        accent: DesignTokensV5.Colors.secondary
                    )
                    expenseStatCard(
                        label: "Avg ticket",
                        value: formatCurrency(avgTicket),
                        accent: DesignTokensV5.Colors.info
                    )
                    expenseStatCard(
                        label: "Budget vs spent",
                        value: budgetTotalForMonth > 0
                            ? "\(budgetRemaining >= 0 ? "Remaining" : "Over") \(budgetProgressText)"
                            : "Set budgets",
                        accent: DesignTokensV5.Colors.cardBorder(isDarkMode)
                    )
                }

                if let lastExpense {
                    Text("Last entry · \(lastExpense.date.formatted(.dateTime.month().day().year())) · \(lastExpense.description)")
                        .font(DesignTokensV5.Typography.labelSmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }
            }
        }
    }

    private var expenseCategoryBreakdownTile: some View {
        LayeredTileV5(variant: .cobalt, depth: .level3, isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("EXPENSE CATEGORY BREAKDOWN")
                            .font(DesignTokensV5.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        Text("Budget vs spend by group")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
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
                        .font(DesignTokensV5.Typography.labelSmall)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
                    }
                }

                budgetCashflowSummary

                if groupedBudgetRows.isEmpty {
                    Text("No budgets or spend for this month.")
                        .font(DesignTokensV5.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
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

    private var expensesLedgerTile: some View {
        LayeredTileV5(variant: .cobalt, depth: .level3, isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("EXPENSES")
                            .font(DesignTokensV5.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        Text("Track every personal spend")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    Button {
                        showingAddExpense = true
                    } label: {
                        Text("+ Expense")
                            .font(DesignTokensV5.Typography.labelSmall)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
                    }
                }

                Text("Logged expenses: \(displayExpenses.count)")
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                VStack(spacing: 10) {
                    filterPill(label: "Month", selection: $selectedMonthFilter, options: monthOptions.map { ($0.value, $0.label) })
                    filterPill(label: "Category", selection: $selectedCategoryFilter, options: categoryOptions.map { ($0, $0 == "all" ? "All" : $0) })
                    filterPill(label: "Account", selection: $selectedAccountFilter, options: accountOptions)
                }

                TextField("Search description, category, notes", text: $searchText)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                if filteredExpenses.isEmpty {
                    Text("No expense entries yet.")
                        .font(DesignTokensV5.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                } else {
                    VStack(spacing: 0) {
                        ForEach(filteredExpenses.prefix(8), id: \.id) { expense in
                            expenseRow(expense)

                            if expense.id != filteredExpenses.prefix(8).last?.id {
                                Divider()
                                    .background(DesignTokensV5.Colors.cardBorder(isDarkMode))
                                    .padding(.leading, 52)
                            }
                        }
                    }
                }
            }
        }
    }

    private var budgetCashflowSummary: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("BUDGET CASHFLOW")
                        .font(DesignTokensV5.Typography.micro)
                        .tracking(2)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    Text(formatCurrency(spentForBudgetMonth))
                        .font(DesignTokensV5.Typography.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                    Text(budgetTotalForMonth > 0
                         ? "of \(formatCurrency(budgetTotalForMonth)) budget · \(Int(budgetProgress))% used"
                         : "Set budgets to track monthly cashflow")
                        .font(DesignTokensV5.Typography.labelSmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }

                Spacer()

                if budgetTotalForMonth > 0 {
                    Text("\(budgetRemaining >= 0 ? "Remaining" : "Over") \(formatCurrency(abs(budgetRemaining)))")
                        .font(DesignTokensV5.Typography.labelSmall)
                        .foregroundStyle(budgetRemaining >= 0 ? DesignTokensV5.Colors.info : DesignTokensV5.Colors.negative)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
                }
            }

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(DesignTokensV5.Colors.cardBorder(isDarkMode).opacity(0.4))
                    .frame(height: 6)

                Capsule()
                    .fill(LinearGradient(colors: [DesignTokensV5.Colors.info, DesignTokensV5.Colors.chartRose], startPoint: .leading, endPoint: .trailing))
                    .frame(width: budgetTotalForMonth > 0 ? max(6, CGFloat(budgetProgress / 100) * 240) : 30, height: 6)
            }
        }
        .padding(12)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func budgetGroupRow(_ row: BudgetGroupRow) -> some View {
        let maxValue = max(row.budget, row.spent, 1)
        let budgetWidth = row.budget / maxValue
        let spentWidth = row.spent / maxValue

        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(row.group)
                    .font(DesignTokensV5.Typography.bodySmall)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                Spacer()
                Text("\(formatCurrency(row.spent)) spent")
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }

            budgetBar(label: "Budget", value: row.budget, progress: budgetWidth, color: DesignTokensV5.Colors.info)
            budgetBar(label: "Spent", value: row.spent, progress: spentWidth, color: DesignTokensV5.Colors.chartRose)
        }
        .padding(12)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func budgetBar(label: String, value: Double, progress: Double, color: Color) -> some View {
        HStack(spacing: 8) {
            Text(label.uppercased())
                .font(DesignTokensV5.Typography.micro)
                .tracking(2)
                .frame(width: 62, alignment: .leading)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(DesignTokensV5.Colors.cardBorder(isDarkMode).opacity(0.4))
                    .frame(height: 6)
                Capsule()
                    .fill(color.opacity(0.7))
                    .frame(width: max(10, CGFloat(progress) * 140), height: 6)
            }

            Spacer()

            Text(formatCurrency(value))
                .font(DesignTokensV5.Typography.labelSmall)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
        }
    }

    private func expenseStatCard(label: String, value: String, accent: Color) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(label.uppercased())
                    .font(DesignTokensV5.Typography.micro)
                    .tracking(2)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                Text(value)
                    .font(DesignTokensV5.Typography.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                    .lineLimit(2)
            }

            Spacer()

            Circle()
                .fill(accent.opacity(0.2))
                .frame(width: 36, height: 36)
                .overlay {
                    Image(systemName: "wallet.pass")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(accent)
                }
        }
        .padding(12)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func expenseRow(_ expense: APIExpense) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(DesignTokensV5.Colors.chartRose.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(DesignTokensV5.Colors.chartRose)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(expense.description)
                    .font(DesignTokensV5.Typography.body)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                    .lineLimit(1)

                Text("\(expense.category ?? "Other") · \(expense.date.formatted(.dateTime.month(.abbreviated).day()))")
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }

            Spacer()

            Text(formatCurrency(expense.amount, currency: expense.currency))
                .font(DesignTokensV5.Typography.body)
                .fontWeight(.semibold)
                .foregroundStyle(DesignTokensV5.Colors.negative)
        }
        .padding(.vertical, 8)
    }

    private func filterPill(label: String, selection: Binding<String>, options: [(String, String)]) -> some View {
        HStack(spacing: 8) {
            Text(label.uppercased())
                .font(DesignTokensV5.Typography.micro)
                .tracking(2)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            Menu {
                ForEach(options, id: \.0) { option in
                    Button(option.1) {
                        selection.wrappedValue = option.0
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(options.first { $0.0 == selection.wrappedValue }?.1 ?? options.first?.1 ?? "All")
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

    private func actionPill(title: String, icon: String) -> some View {
        Button {
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(DesignTokensV5.Typography.labelSmall)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var budgetProgressText: String {
        guard budgetTotalForMonth > 0 else { return "0%" }
        return "\(Int(budgetProgress))%"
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

    private func monthLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yyyy"
        return formatter.string(from: date)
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
                recurrence: .MONTHLY,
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

    private var dummyAccounts: [APIAccount] {
        [
            APIAccount(
                id: "acct-1",
                name: "Chase Checking",
                category: .SAVINGS,
                currency: .USD,
                balance: 16500,
                recentTransactions: nil
            ),
            APIAccount(
                id: "acct-2",
                name: "Primary Savings",
                category: .DEPOSIT,
                currency: .USD,
                balance: 8600,
                recentTransactions: nil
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
    ExpensesView()
}
