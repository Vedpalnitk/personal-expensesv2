//
//  MoneyFlowView.swift
//  SparrowExpenses
//

import SwiftUI

struct MoneyFlowView: View {
    @StateObject private var viewModel = MoneyFlowViewModel()
    @Environment(\.colorScheme) private var colorScheme

    @State private var showingProfile = false
    @State private var selectedCurrency: Currency?
    @State private var selectedMonth = ""
    @AppStorage("moneyflow-include-transfers") private var includeTransfers = false
    @AppStorage("moneyflow-include-investments") private var includeInvestments = true

    private var isDarkMode: Bool { colorScheme == .dark }
    private var accentCyan: Color { DesignTokensV6.Accent.primary(isDarkMode) }
    private var accentRose: Color { Color(hex: "EC4899") ?? .pink }

    private var useDummyData: Bool {
        viewModel.errorMessage != nil || viewModel.entries.isEmpty
    }

    private var displayCurrencies: [Currency] {
        useDummyData ? [.USD, .INR] : viewModel.preferredCurrencies
    }

    private var displayCurrency: Currency {
        if let selectedCurrency {
            return selectedCurrency
        }
        return useDummyData ? .USD : viewModel.primaryCurrency
    }

    private var displayEntries: [APILedgerEntry] {
        let source = useDummyData ? dummyLedgerEntries : viewModel.entries
        return source.filter { $0.currency == displayCurrency }
    }

    private var monthOptions: [(value: String, label: String)] {
        var options: [String: String] = [:]
        displayEntries.forEach { entry in
            let date = entry.dateValue ?? entry.date
            let key = monthKey(date)
            if options[key] == nil {
                options[key] = monthLabel(date)
            }
        }
        return options.sorted { $0.key > $1.key }.map { ($0.key, $0.value) }
    }

    private var filteredEntries: [APILedgerEntry] {
        displayEntries.filter { entry in
            if !includeTransfers && entry.type == .TRANSFER { return false }
            if !includeInvestments && entry.type == .INVESTMENT { return false }
            let date = entry.dateValue ?? entry.date
            return monthKey(date) == selectedMonth
        }
    }

    private var inflowGroups: [FlowCategory] {
        let totals = filteredEntries.reduce(into: [String: Double]()) { result, entry in
            guard entry.type == .INCOME else { return }
            let key = entry.category ?? "Other"
            result[key, default: 0] += abs(entry.amount)
        }
        return totals
            .map { FlowCategory(name: $0.key, value: $0.value) }
            .sorted { $0.value > $1.value }
            .prefix(4)
            .map { $0 }
    }

    private var outflowGroups: [FlowCategory] {
        let totals = filteredEntries.reduce(into: [String: Double]()) { result, entry in
            guard entry.type == .EXPENSE || entry.type == .INVESTMENT else { return }
            let key = entry.category ?? "Other"
            result[key, default: 0] += abs(entry.amount)
        }
        return totals
            .map { FlowCategory(name: $0.key, value: $0.value) }
            .sorted { $0.value > $1.value }
            .prefix(4)
            .map { $0 }
    }

    private var totalInflow: Double {
        filteredEntries
            .filter { $0.type == .INCOME }
            .reduce(0) { $0 + abs($1.amount) }
    }

    private var totalOutflow: Double {
        filteredEntries
            .filter { $0.type == .EXPENSE || $0.type == .INVESTMENT }
            .reduce(0) { $0 + abs($1.amount) }
    }

    var body: some View {
        MoneyflowRootView(
            isDarkMode: isDarkMode,
            accentCyan: accentCyan,
            showingProfile: $showingProfile
        ) {
            content
        }
        .onAppear {
            if selectedCurrency == nil {
                selectedCurrency = displayCurrencies.first
            }
            if selectedMonth.isEmpty, let first = monthOptions.first {
                selectedMonth = first.value
            }
        }
        .onChange(of: displayCurrencies) { _, newValue in
            guard let first = newValue.first else { return }
            if selectedCurrency == nil || !newValue.contains(selectedCurrency ?? first) {
                selectedCurrency = first
            }
        }
        .onChange(of: monthOptions.map(\.value)) { _, newValue in
            guard let first = newValue.first else { return }
            if selectedMonth.isEmpty || !newValue.contains(selectedMonth) {
                selectedMonth = first
            }
        }
        .task {
            await viewModel.loadMoneyflowData()
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.entries.isEmpty && !useDummyData {
            ProgressView("Loading...")
                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
        } else {
                    ScrollView {
                        MoneyflowPanelView(
                            displayCurrencies: displayCurrencies,
                            selectedCurrency: $selectedCurrency,
                            monthOptions: monthOptions,
                            selectedMonth: $selectedMonth,
                            includeTransfers: $includeTransfers,
                            includeInvestments: $includeInvestments,
                            inflowGroups: inflowGroups,
                            outflowGroups: outflowGroups,
                            totalInflow: totalInflow,
                            totalOutflow: totalOutflow,
                            currencySymbol: displayCurrency.symbol,
                            isDarkMode: isDarkMode,
                            accentRose: accentRose
                        )
                        .padding()
                    }
            .refreshable {
                await viewModel.loadMoneyflowData()
            }
        }
    }

    private func monthKey(_ date: Date) -> String {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        return String(format: "%04d-%02d", year, month)
    }

    private func monthLabel(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).year())
    }

    private var dummyLedgerEntries: [APILedgerEntry] {
        let calendar = Calendar.current
        let now = Date()
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        return [
            APILedgerEntry(id: "i1", kind: "INCOME", description: "Salary", amount: 5200, currency: .USD, dateLabel: monthStart, dateValue: monthStart, category: "Salary", paidBy: nil, notes: nil),
            APILedgerEntry(id: "i2", kind: "INCOME", description: "Freelance", amount: 900, currency: .USD, dateLabel: monthStart, dateValue: monthStart, category: "Side income", paidBy: nil, notes: nil),
            APILedgerEntry(id: "e1", kind: "EXPENSE", description: "Rent", amount: -1600, currency: .USD, dateLabel: monthStart, dateValue: monthStart, category: "Housing", paidBy: nil, notes: nil),
            APILedgerEntry(id: "e2", kind: "EXPENSE", description: "Groceries", amount: -420, currency: .USD, dateLabel: monthStart, dateValue: monthStart, category: "Essentials", paidBy: nil, notes: nil),
            APILedgerEntry(id: "e3", kind: "EXPENSE", description: "Dining", amount: -260, currency: .USD, dateLabel: monthStart, dateValue: monthStart, category: "Lifestyle", paidBy: nil, notes: nil),
            APILedgerEntry(id: "e4", kind: "INVESTMENT", description: "Index fund", amount: -700, currency: .USD, dateLabel: monthStart, dateValue: monthStart, category: "Investments", paidBy: nil, notes: nil),
            APILedgerEntry(id: "t1", kind: "TRANSFER", description: "Savings transfer", amount: -500, currency: .USD, dateLabel: monthStart, dateValue: monthStart, category: "Transfers", paidBy: nil, notes: nil)
        ]
    }
}

#Preview {
    MoneyFlowView()
}
