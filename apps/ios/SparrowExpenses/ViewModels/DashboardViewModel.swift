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
    @Published var categories: [APIExpenseCategory] = []
    @Published var budgets: [APIBudget] = []
    @Published var accounts: [APIAccount] = []
    @Published var ledgerEntries: [APILedgerEntry] = []
    @Published var primaryCurrency: Currency = .USD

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
            self.categories = expensesResponse.categories ?? metadataResponse.categories?.expense ?? []
            self.incomes = incomeResponse.income
            self.accounts = metadataResponse.accounts ?? []
            self.ledgerEntries = ledgerResponse.entries

            if let currencies = metadataResponse.currencies {
                self.primaryCurrency = currencies.primary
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
