//
//  DashboardViewModel.swift
//  SparrowExpenses
//
//  ViewModel for Dashboard - fetches real data from API
//

import Foundation
import SwiftUI
import Combine

@MainActor
class DashboardViewModel: ObservableObject {
    // MARK: - Published State
    @Published var expenses: [APIExpense] = []
    @Published var incomes: [APIIncome] = []
    @Published var categories: [String] = []  // Category names
    @Published var budgets: [APIBudget] = []
    @Published var accounts: [APIAccount] = []
    @Published var ledgerEntries: [APILedgerEntry] = []
    @Published var primaryCurrency: Currency = .USD
    @Published var secondaryCurrency: Currency?

    @Published var isLoading = false
    @Published var errorMessage: String?

    // MARK: - Computed Properties

    var totalSpentThisMonth: Double {
        let now = Date()
        let calendar = Calendar.current
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!

        return expenses
            .filter { $0.date >= startOfMonth }
            .reduce(0) { $0 + $1.amount }
    }

    var totalSpentLastMonth: Double {
        let now = Date()
        let calendar = Calendar.current
        guard let lastMonth = calendar.date(byAdding: .month, value: -1, to: now),
              let startOfLastMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: lastMonth)),
              let endOfLastMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startOfLastMonth)
        else { return 0 }

        return expenses
            .filter { $0.date >= startOfLastMonth && $0.date <= endOfLastMonth }
            .reduce(0) { $0 + $1.amount }
    }

    var monthOverMonthChange: Double {
        guard totalSpentLastMonth > 0 else { return 0 }
        return ((totalSpentThisMonth - totalSpentLastMonth) / totalSpentLastMonth) * 100
    }

    var totalIncomeThisMonth: Double {
        let now = Date()
        let calendar = Calendar.current
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!

        return incomes
            .filter { $0.date >= startOfMonth }
            .reduce(0) { $0 + $1.amount }
    }

    var recentExpenses: [APIExpense] {
        Array(expenses.sorted { $0.date > $1.date }.prefix(5))
    }

    var recentLedgerEntries: [APILedgerEntry] {
        Array(ledgerEntries.sorted { $0.date > $1.date }.prefix(5))
    }

    var expensesByCategory: [(String, Double)] {
        let now = Date()
        let calendar = Calendar.current
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!

        let thisMonthExpenses = expenses.filter { $0.date >= startOfMonth }

        var categoryTotals: [String: Double] = [:]

        for expense in thisMonthExpenses {
            let categoryName = expense.category ?? "Uncategorized"
            categoryTotals[categoryName, default: 0] += expense.amount
        }

        return categoryTotals
            .map { ($0.key, $0.value) }
            .sorted { $0.1 > $1.1 }
    }

    var dailyExpensesThisWeek: [(Date, Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let weekAgo = calendar.date(byAdding: .day, value: -6, to: today) else { return [] }

        var result: [(Date, Double)] = []
        for dayOffset in 0...6 {
            guard let date = calendar.date(byAdding: .day, value: dayOffset, to: weekAgo) else { continue }
            let dayExpenses = expenses.filter {
                calendar.isDate($0.date, inSameDayAs: date)
            }
            let total = dayExpenses.reduce(0) { $0 + $1.amount }
            result.append((date, total))
        }
        return result
    }

    var currentBudget: APIBudget? {
        let calendar = Calendar.current
        let now = Date()
        let month = calendar.component(.month, from: now)
        let year = calendar.component(.year, from: now)
        return budgets.first { $0.month == month && $0.year == year }
    }

    var budgetProgress: Double {
        guard let budget = currentBudget, budget.amount > 0 else { return 0 }
        let spent = budget.spent ?? totalSpentThisMonth
        return min(spent / budget.amount, 1.0)
    }

    var transactionCountThisMonth: Int {
        let now = Date()
        let calendar = Calendar.current
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
        return expenses.filter { $0.date >= startOfMonth }.count
    }

    var categoriesUsedThisMonth: Int {
        expensesByCategory.count
    }

    var averagePerDay: Double {
        let daysInMonth = Calendar.current.component(.day, from: Date())
        return daysInMonth > 0 ? totalSpentThisMonth / Double(daysInMonth) : 0
    }

    var totalAccountBalance: Double {
        accounts.reduce(0) { $0 + ($1.balance ?? 0) }
    }

    var preferredCurrencies: [Currency] {
        var currencies = [primaryCurrency]
        if let secondaryCurrency, secondaryCurrency != primaryCurrency {
            currencies.append(secondaryCurrency)
        }
        return currencies
    }

    struct NetWorthEntry: Identifiable {
        let id: String
        let currency: Currency
        let cash: Double
        let due: Double
        let net: Double
    }

    struct NetWorthTrend: Identifiable {
        let id: String
        let currency: Currency
        let values: [Double]
        let dates: [Date]
        let change: Double
        let changePct: Double
    }

    var netWorthByCurrency: [NetWorthEntry] {
        preferredCurrencies.map { currency in
            let cash = accounts
                .filter { $0.currency == currency && $0.category != .CREDIT_CARD }
                .reduce(0) { $0 + ($1.balance ?? 0) }
            let due = accounts
                .filter { $0.currency == currency && $0.category == .CREDIT_CARD }
                .reduce(0) { $0 + ($1.balance ?? 0) }
            return NetWorthEntry(
                id: currency.rawValue,
                currency: currency,
                cash: cash,
                due: due,
                net: cash - due
            )
        }
    }

    var netWorthTrends: [NetWorthTrend] {
        let months = recentMonthStarts(count: 6)
        let monthKeys = months.map(monthKey)

        return netWorthByCurrency.map { entry in
            var flowMap: [String: Double] = [:]
            ledgerEntries
                .filter { $0.currency == entry.currency && $0.kind != "TRANSFER" }
                .forEach { row in
                    let date = row.dateValue ?? row.date
                    let key = monthKey(date)
                    let delta: Double
                    switch row.kind {
                    case "INCOME":
                        delta = row.amount
                    case "EXPENSE", "INVESTMENT":
                        delta = -row.amount
                    default:
                        delta = 0
                    }
                    flowMap[key, default: 0] += delta
                }

            var values = Array(repeating: 0.0, count: months.count)
            if let lastIndex = values.indices.last {
                values[lastIndex] = entry.net
                for index in stride(from: lastIndex - 1, through: 0, by: -1) {
                    let nextKey = monthKeys[index + 1]
                    let delta = flowMap[nextKey] ?? 0
                    values[index] = values[index + 1] - delta
                }
            }

            let previous = values.count > 1 ? values[values.count - 2] : entry.net
            let change = entry.net - previous
            let changePct = previous == 0 ? 0 : (change / abs(previous)) * 100

            return NetWorthTrend(
                id: entry.currency.rawValue,
                currency: entry.currency,
                values: values,
                dates: months,
                change: change,
                changePct: changePct
            )
        }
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

    // MARK: - Data Loading

    func loadDashboardData() async {
        isLoading = true
        errorMessage = nil

        let calendar = Calendar.current
        let now = Date()
        let currentMonth = calendar.component(.month, from: now)
        let currentYear = calendar.component(.year, from: now)

        // Debug: Check if we have a token
        let token = AuthManager.shared.token
        print("🔐 Dashboard loading - Token available: \(token != nil)")
        if let token = token {
            print("🔐 Token prefix: \(String(token.prefix(10)))...")
        }

        do {
            // Load expenses and metadata first to get primary currency
            async let expensesTask = ExpenseService.shared.fetchExpenses()
            async let incomeTask = IncomeService.shared.fetchIncome()
            async let metadataTask = MetadataService.shared.fetchMetadata()
            async let ledgerTask = LedgerService.shared.fetchLedger()

            let (expensesResponse, incomeResponse, metadataResponse, ledgerResponse) = try await (
                expensesTask,
                incomeTask,
                metadataTask,
                ledgerTask
            )

            // Update state
            self.expenses = expensesResponse.expenses
            self.categories = expensesResponse.categories ?? []
            self.incomes = incomeResponse.income
            self.accounts = metadataResponse.accounts ?? []
            self.ledgerEntries = ledgerResponse.entries

            if let currencies = metadataResponse.currencies {
                self.primaryCurrency = currencies.primary
                self.secondaryCurrency = currencies.secondary
            }

            // Fetch budgets with the correct currency
            let budgetsResponse = try await BudgetService.shared.fetchBudgets(
                month: currentMonth,
                year: currentYear,
                currency: self.primaryCurrency
            )
            self.budgets = budgetsResponse.budgets

        } catch let error as APIError {
            switch error {
            case .unauthorized:
                errorMessage = "Session expired. Please log in again."
                // Clear the session so user goes back to login
                AuthManager.shared.clearSession()
            case .networkError(let underlying):
                errorMessage = "Network error: \(underlying.localizedDescription)"
            case .decodingError(let underlying):
                errorMessage = "Data error: \(underlying.localizedDescription)"
            case .serverError(let message):
                errorMessage = "Server error: \(message)"
            default:
                errorMessage = "Error: \(error)"
            }
            print("Dashboard load error: \(error)")
        } catch {
            errorMessage = "Unexpected error: \(error.localizedDescription)"
            print("Dashboard load error: \(error)")
        }

        isLoading = false
    }

    func refresh() async {
        await loadDashboardData()
    }
}
