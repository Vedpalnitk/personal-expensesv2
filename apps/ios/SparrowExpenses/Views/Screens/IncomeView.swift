//
//  IncomeView.swift
//  SparrowExpenses
//

import SwiftUI
import Charts

struct IncomeView: View {
    @StateObject private var viewModel = IncomeViewModel()
    @Environment(\.colorScheme) private var colorScheme

    @State private var showingProfile = false
    @State private var selectedCurrency: Currency?
    @State private var searchText = ""
    @State private var selectedCategory = "all"

    private var isDarkMode: Bool { colorScheme == .dark }

    private var accentCyan: Color { DesignTokensV5.Colors.info }

    private var useDummyData: Bool {
        viewModel.errorMessage != nil || viewModel.incomes.isEmpty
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

    private var displayIncomes: [APIIncome] {
        let source = useDummyData ? dummyIncomes : viewModel.incomes
        return source.filter { $0.currency == displayCurrency }
    }

    private var incomeCategories: [String] {
        let names = displayIncomes.compactMap { $0.categoryName }.filter { !$0.isEmpty }
        let unique = Array(Set(names)).sorted()
        return ["all"] + unique
    }

    private var filteredIncomes: [APIIncome] {
        displayIncomes.filter { income in
            let categoryName = income.categoryName ?? "Other"
            if selectedCategory != "all" && categoryName != selectedCategory {
                return false
            }
            if searchText.isEmpty {
                return true
            }
            let term = searchText.lowercased()
            return income.description.lowercased().contains(term) ||
                categoryName.lowercased().contains(term) ||
                (income.accountName ?? "").lowercased().contains(term)
        }
    }

    private var monthToDateIncome: Double {
        let key = monthKey(Date())
        return displayIncomes
            .filter { monthKey($0.date) == key }
            .reduce(0) { $0 + $1.amount }
    }

    private var recurringIncome: Double {
        displayIncomes
            .filter { ($0.recurrence ?? .NONE) != .NONE }
            .reduce(0) { $0 + $1.amount }
    }

    private var oneOffIncome: Double {
        let total = displayIncomes.reduce(0) { $0 + $1.amount }
        return total - recurringIncome
    }

    private var topIncomeCategory: String {
        let totals = displayIncomes.reduce(into: [String: Double]()) { result, income in
            let key = income.categoryName ?? "Other"
            result[key, default: 0] += income.amount
        }
        let sorted = totals.sorted { $0.value > $1.value }
        return sorted.first?.key ?? "—"
    }

    private var latestIncome: APIIncome? {
        displayIncomes.sorted { $0.date > $1.date }.first
    }

    private var cadenceData: [(Date, Double)] {
        let months = recentMonthStarts(count: 6)
        let totals = displayIncomes.reduce(into: [String: Double]()) { result, income in
            result[monthKey(income.date), default: 0] += income.amount
        }
        return months.map { month in
            (month, totals[monthKey(month)] ?? 0)
        }
    }

    private var incomeMixData: [(String, Double)] {
        let totals = displayIncomes.reduce(into: [String: Double]()) { result, income in
            let key = income.categoryName ?? "Other"
            result[key, default: 0] += income.amount
        }
        return totals
            .map { ($0.key, $0.value) }
            .sorted { $0.1 > $1.1 }
            .prefix(6)
            .map { $0 }
    }

    private var savingsAccounts: [APIAccount] {
        let source = useDummyData ? dummyAccounts : viewModel.accounts
        return source.filter { $0.category == .SAVINGS || $0.category == .DEPOSIT }
    }

    private var totalSavings: Double {
        savingsAccounts.reduce(0) { $0 + ($1.balance ?? 0) }
    }

    private var topSavingsAccounts: [APIAccount] {
        Array(savingsAccounts.sorted { ($0.balance ?? 0) > ($1.balance ?? 0) }.prefix(3))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                v5Background

                if viewModel.isLoading && viewModel.incomes.isEmpty && !useDummyData {
                    ProgressView("Loading...")
                        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            incomeOverviewTile
                            cadenceAndMixRow
                            savingsTile
                            incomeLedgerTile
                        }
                        .padding()
                    }
                    .refreshable {
                        await viewModel.loadIncomeData()
                    }
                }
            }
            .navigationTitle("Income")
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
                await viewModel.loadIncomeData()
            }
        }
    }

    private var incomeOverviewTile: some View {
        LayeredTileV5(variant: .aurora, depth: .level3, isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("INCOME OVERVIEW")
                            .font(DesignTokensV5.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

                        Text("Salary, bonus, and other intake feeding your savings accounts")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }

                    Spacer()

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            currencySwitcher(options: displayCurrencies)
                            actionPill(title: "+ Income", icon: "sparkles")
                            actionPill(title: "+ Transfer", icon: "arrow.triangle.2.circlepath")
                            actionPill(title: "+ Remittance", icon: "arrow.left.arrow.right")
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    incomeStatCard(
                        label: "Month-to-date",
                        value: formatCurrency(monthToDateIncome),
                        accent: DesignTokensV5.Colors.positive
                    )
                    incomeStatCard(
                        label: "Recurring income",
                        value: formatCurrency(recurringIncome),
                        accent: DesignTokensV5.Colors.secondary
                    )
                    incomeStatCard(
                        label: "One-time income",
                        value: formatCurrency(oneOffIncome),
                        accent: DesignTokensV5.Colors.info
                    )
                    incomeStatCard(
                        label: "Top category",
                        value: topIncomeCategory,
                        accent: DesignTokensV5.Colors.cardBorder(isDarkMode)
                    )
                }

                if let latestIncome {
                    Text("Last deposit · \(latestIncome.date.formatted(.dateTime.month().day().year())) · \(latestIncome.description)")
                        .font(DesignTokensV5.Typography.labelSmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }
            }
        }
    }

    private var cadenceAndMixRow: some View {
        VStack(spacing: 16) {
            LayeredTileV5(variant: .graphite, depth: .level3, isDarkMode: isDarkMode) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("INCOME CADENCE")
                                .font(DesignTokensV5.Typography.micro)
                                .tracking(2)
                                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                            Text("Monthly inflows")
                                .font(DesignTokensV5.Typography.bodySmall)
                                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        }
                        Spacer()
                    }

                    if cadenceData.allSatisfy({ $0.1 == 0 }) {
                        Text("No income data yet.")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    } else {
                        Chart {
                            ForEach(cadenceData, id: \.0) { item in
                                BarMark(
                                    x: .value("Month", item.0, unit: .month),
                                    y: .value("Income", item.1)
                                )
                                .foregroundStyle(DesignTokensV5.Colors.info)
                                .cornerRadius(6)

                                LineMark(
                                    x: .value("Month", item.0, unit: .month),
                                    y: .value("Income", item.1)
                                )
                                .interpolationMethod(.catmullRom)
                                .lineStyle(StrokeStyle(lineWidth: 2))
                                .foregroundStyle(DesignTokensV5.Colors.secondary)
                            }
                        }
                        .frame(height: 220)
                        .chartYAxis {
                            AxisMarks(position: .leading) { _ in
                                AxisGridLine()
                                    .foregroundStyle(DesignTokensV5.Colors.cardBorder(isDarkMode))
                                AxisValueLabel()
                                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                            }
                        }
                        .chartXAxis {
                            AxisMarks(values: .stride(by: .month)) { value in
                                AxisValueLabel(format: .dateTime.month(.abbreviated))
                                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                            }
                        }
                    }
                }
            }

            LayeredTileV5(variant: .rose, depth: .level3, isDarkMode: isDarkMode) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("INCOME MIX")
                                .font(DesignTokensV5.Typography.micro)
                                .tracking(2)
                                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                            Text("Top categories by total")
                                .font(DesignTokensV5.Typography.bodySmall)
                                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        }
                        Spacer()
                    }

                    if incomeMixData.isEmpty {
                        Text("No income data yet.")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    } else {
                        Chart(incomeMixData, id: \.0) { item in
                            SectorMark(
                                angle: .value("Total", item.1),
                                innerRadius: .ratio(0.5),
                                angularInset: 1
                            )
                            .foregroundStyle(by: .value("Category", item.0))
                        }
                        .frame(height: 220)
                        .chartLegend(position: .bottom, spacing: 12)
                    }
                }
            }
        }
    }

    private var savingsTile: some View {
        LayeredTileV5(variant: .midnight, depth: .level3, isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAVINGS & DEPOSITS")
                            .font(DesignTokensV5.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        Text("Compact summary")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }
                    Spacer()
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    summaryCard(
                        title: "Total on hand",
                        value: formatCurrency(totalSavings),
                        footnote: "Accounts: \(savingsAccounts.count)",
                        accent: DesignTokensV5.Colors.positive
                    )

                    summaryCard(
                        title: "Latest deposit",
                        value: latestIncome?.description ?? "No deposits",
                        footnote: latestIncome.map { formatCurrency($0.amount) } ?? "Add income to track",
                        accent: DesignTokensV5.Colors.info
                    )
                }

                summaryCardList(title: "Top accounts", rows: topSavingsAccounts)
            }
        }
    }

    private var incomeLedgerTile: some View {
        LayeredTileV5(variant: .sunset, depth: .level3, isDarkMode: isDarkMode) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("INCOME LEDGER")
                            .font(DesignTokensV5.Typography.micro)
                            .tracking(2)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                        Text("Salary, bonus, and other intake")
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                    }
                    Spacer()

                    Button {
                    } label: {
                        Text("Log income")
                            .font(DesignTokensV5.Typography.labelSmall)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
                    }
                }

                HStack(spacing: 12) {
                    TextField("Search salary, bonus, notes", text: $searchText)
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
                        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                    Menu {
                        ForEach(incomeCategories, id: \.self) { category in
                            Button {
                                selectedCategory = category
                            } label: {
                                Text(category == "all" ? "All" : category)
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(selectedCategory == "all" ? "All" : selectedCategory)
                            Image(systemName: "chevron.down")
                        }
                        .font(DesignTokensV5.Typography.labelSmall)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: Capsule())
                    }
                }

                if filteredIncomes.isEmpty {
                    Text("No income entries yet.")
                        .font(DesignTokensV5.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                } else {
                    VStack(spacing: 0) {
                        ForEach(filteredIncomes.prefix(7), id: \.id) { income in
                            incomeRow(income)
                            if income.id != filteredIncomes.prefix(7).last?.id {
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

    private func incomeStatCard(label: String, value: String, accent: Color) -> some View {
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
                    Image(systemName: "banknote")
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

    private func summaryCard(title: String, value: String, footnote: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(DesignTokensV5.Typography.micro)
                .tracking(2)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            Text(value)
                .font(DesignTokensV5.Typography.body)
                .fontWeight(.semibold)
                .foregroundStyle(accent)

            Text(footnote)
                .font(DesignTokensV5.Typography.labelSmall)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
        }
        .padding(12)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func summaryCardList(title: String, rows: [APIAccount]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(DesignTokensV5.Typography.micro)
                .tracking(2)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            if rows.isEmpty {
                Text("No balances yet.")
                    .font(DesignTokensV5.Typography.bodySmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            } else {
                ForEach(rows, id: \.id) { account in
                    HStack {
                        Text(account.name)
                            .font(DesignTokensV5.Typography.bodySmall)
                            .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                        Spacer()
                        Text(formatCurrency(account.balance ?? 0, currency: account.currency))
                            .font(DesignTokensV5.Typography.bodySmall)
                            .fontWeight(.semibold)
                            .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                    }
                }
            }
        }
        .padding(12)
        .background(DesignTokensV5.Colors.cardBackground(isDarkMode), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
    }

    private func incomeRow(_ income: APIIncome) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(DesignTokensV5.Colors.info.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay {
                    Image(systemName: "arrow.down")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(DesignTokensV5.Colors.info)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(income.description)
                    .font(DesignTokensV5.Typography.body)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                    .lineLimit(1)

                Text("\(income.categoryName ?? "Other") · \(income.date.formatted(.dateTime.month(.abbreviated).day()))")
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }

            Spacer()

            Text(formatCurrency(income.amount, currency: income.currency))
                .font(DesignTokensV5.Typography.body)
                .fontWeight(.semibold)
                .foregroundStyle(DesignTokensV5.Colors.positive)
        }
        .padding(.vertical, 8)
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

    private func recentMonthStarts(count: Int) -> [Date] {
        let calendar = Calendar.current
        let now = Date()
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        return (0..<count).compactMap { offset in
            calendar.date(byAdding: .month, value: -(count - 1 - offset), to: startOfMonth)
        }
    }

    private func monthKey(_ date: Date) -> String {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        return "\(year)-\(month)"
    }

    private var dummyIncomes: [APIIncome] {
        [
            APIIncome(
                id: "income-1",
                description: "Salary Deposit",
                amount: 5200,
                currency: .USD,
                receivedDate: ISO8601DateFormatter().string(from: Date().addingTimeInterval(-86400 * 5)),
                categoryId: "salary",
                categoryName: "Salary",
                categorySlug: "salary",
                accountId: "acct-1",
                accountName: "Chase Checking",
                notes: nil,
                recurrence: .MONTHLY,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            ),
            APIIncome(
                id: "income-2",
                description: "Freelance Work",
                amount: 850,
                currency: .USD,
                receivedDate: ISO8601DateFormatter().string(from: Date().addingTimeInterval(-86400 * 12)),
                categoryId: "freelance",
                categoryName: "Freelance",
                categorySlug: "freelance",
                accountId: "acct-2",
                accountName: "Primary Savings",
                notes: nil,
                recurrence: .NONE,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            ),
            APIIncome(
                id: "income-3",
                description: "Bonus",
                amount: 1200,
                currency: .USD,
                receivedDate: ISO8601DateFormatter().string(from: Date().addingTimeInterval(-86400 * 20)),
                categoryId: "bonus",
                categoryName: "Bonus",
                categorySlug: "bonus",
                accountId: "acct-2",
                accountName: "Primary Savings",
                notes: nil,
                recurrence: .NONE,
                recurrenceEndDate: nil,
                recurrenceCount: nil
            )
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
}

#Preview {
    IncomeView()
}
