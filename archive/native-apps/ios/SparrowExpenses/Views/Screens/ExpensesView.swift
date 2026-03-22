//
//  ExpensesView.swift
//  SparrowExpenses
//

import SwiftUI

struct ExpensesView: View {
    @StateObject private var viewModel = ExpensesViewModel()
    @Environment(\.colorScheme) private var colorScheme

    @State private var showingAddExpense = false
    @State private var showingProfile = false
    @State private var selectedCurrency: Currency?
    @State private var selectedMonthFilter = "all"
    @State private var selectedCategoryFilter = "all"
    @State private var selectedAccountFilter = "all"
    @State private var searchText = ""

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
                            expensesOverviewTile
                            expensesLedgerTile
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
                        Text("Expenses")
                            .font(DesignTokensV6.Typography.h2)
                            .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                        Spacer()
                    }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        showingAddExpense = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(DesignTokensV6.Typography.title2)
                            .foregroundStyle(accentCyan)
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
        GlassPanelV6(isDarkMode: isDarkMode, variant: .sunset) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("EXPENSES OVERVIEW")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        Text("Personal spending snapshot")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            currencySwitcher(options: displayCurrencies)
                            actionPill(title: "+ Expense", icon: "sparkles")
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    expenseStatCard(
                        label: "Total spend",
                        value: formatCurrency(totalSpend),
                        accent: DesignTokensV6.Status.negative
                    )
                    expenseStatCard(
                        label: "Top sub-group",
                        value: topSubGroup,
                        accent: DesignTokensV6.Accent.secondary(isDarkMode)
                    )
                    expenseStatCard(
                        label: "Avg ticket",
                        value: formatCurrency(avgTicket),
                        accent: accentCyan
                    )
                    expenseStatCard(
                        label: "Entries",
                        value: "\(displayExpenses.count)",
                        accent: DesignTokensV6.Colors.glassBorder(isDarkMode)
                    )
                }

                if let lastExpense {
                    Text("Last entry · \(lastExpense.date.formatted(.dateTime.month().day().year())) · \(lastExpense.description)")
                        .font(DesignTokensV6.Typography.label)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                }
            }
        }
    }

    private var expensesLedgerTile: some View {
        GlassPanelV6(isDarkMode: isDarkMode, variant: .cobalt) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("EXPENSES")
                            .font(DesignTokensV6.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                        Text("Track every personal spend")
                            .font(DesignTokensV6.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    Button {
                        showingAddExpense = true
                    } label: {
                        Text("+ Expense")
                            .font(DesignTokensV6.Typography.label)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
                    }
                }

                Text("Logged expenses: \(displayExpenses.count)")
                    .font(DesignTokensV6.Typography.label)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                VStack(spacing: 10) {
                    filterPill(label: "Month", selection: $selectedMonthFilter, options: monthOptions.map { ($0.value, $0.label) })
                    filterPill(label: "Category", selection: $selectedCategoryFilter, options: categoryOptions.map { ($0, $0 == "all" ? "All" : $0) })
                    filterPill(label: "Account", selection: $selectedAccountFilter, options: accountOptions)
                }

                TextField("Search description, category, notes", text: $searchText)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(DesignTokensV6.Colors.cardBackground(isDarkMode), in: Capsule())
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                if filteredExpenses.isEmpty {
                    Text("No expense entries yet.")
                        .font(DesignTokensV6.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                } else {
                    VStack(spacing: 0) {
                        ForEach(filteredExpenses.prefix(8), id: \.id) { expense in
                            expenseRow(expense)

                            if expense.id != filteredExpenses.prefix(8).last?.id {
                                Divider()
                                    .background(DesignTokensV6.Colors.glassBorder(isDarkMode))
                                    .padding(.leading, 52)
                            }
                        }
                    }
                }
            }
        }
    }

    private func expenseStatCard(label: String, value: String, accent: Color) -> some View {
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
                    Image(systemName: "wallet.pass")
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

    private func expenseRow(_ expense: APIExpense) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(accentRose.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay {
                    Image(systemName: "arrow.up")
                        .font(DesignTokensV6.Typography.custom(size: 16, weight: .light))
                        .foregroundStyle(accentRose)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(expense.description)
                    .font(DesignTokensV6.Typography.body)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                    .lineLimit(1)

                Text("\(expense.category ?? "Other") · \(expense.date.formatted(.dateTime.month(.abbreviated).day()))")
                    .font(DesignTokensV6.Typography.label)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
            }

            Spacer()

            Text(formatCurrency(expense.amount, currency: expense.currency))
                .font(DesignTokensV6.Typography.body)
                .foregroundStyle(DesignTokensV6.Status.negative)
        }
        .padding(.vertical, 8)
    }

    private func filterPill(label: String, selection: Binding<String>, options: [(String, String)]) -> some View {
        HStack(spacing: 8) {
            Text(label.uppercased())
                .font(DesignTokensV6.Typography.micro)
                .tracking(2)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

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

    private func actionPill(title: String, icon: String) -> some View {
        Button {
            showingAddExpense = true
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

}

#Preview {
    ExpensesView()
}
