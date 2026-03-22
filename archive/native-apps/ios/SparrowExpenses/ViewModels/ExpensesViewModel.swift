//
//  ExpensesViewModel.swift
//  SparrowExpenses
//

import Foundation
import SwiftUI
import Combine

@MainActor
final class ExpensesViewModel: ObservableObject {
    @Published var expenses: [APIExpense] = []
    @Published var expenseCategories: [APIExpenseCategory] = []
    @Published var accounts: [APIAccount] = []
    @Published var budgets: [APIBudget] = []
    @Published var categoryGroups: [APICategoryGroup] = []
    @Published var primaryCurrency: Currency = .USD
    @Published var secondaryCurrency: Currency?

    @Published var isLoading = false
    @Published var errorMessage: String?

    var preferredCurrencies: [Currency] {
        var currencies = [primaryCurrency]
        if let secondaryCurrency, secondaryCurrency != primaryCurrency {
            currencies.append(secondaryCurrency)
        }
        return currencies
    }

    func loadExpensesData() async {
        isLoading = true
        errorMessage = nil

        let calendar = Calendar.current
        let now = Date()
        let currentMonth = calendar.component(.month, from: now)
        let currentYear = calendar.component(.year, from: now)

        do {
            async let expensesTask = ExpenseService.shared.fetchExpenses()
            async let metadataTask = MetadataService.shared.fetchMetadata()

            let (expensesResponse, metadataResponse) = try await (expensesTask, metadataTask)

            expenses = expensesResponse.expenses
            expenseCategories = metadataResponse.categories?.expense ?? []
            accounts = metadataResponse.accounts ?? []

            if let currencies = metadataResponse.currencies {
                primaryCurrency = currencies.primary
                secondaryCurrency = currencies.secondary
            }

            let budgetsResponse = try await BudgetService.shared.fetchBudgets(
                month: currentMonth,
                year: currentYear,
                currency: primaryCurrency
            )
            budgets = budgetsResponse.budgets
            categoryGroups = budgetsResponse.categoryGroups ?? metadataResponse.categoryGroups ?? []
        } catch let error as APIError {
            switch error {
            case .unauthorized:
                errorMessage = "Session expired. Please log in again."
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
        } catch {
            errorMessage = "Unexpected error: \(error.localizedDescription)"
        }

        isLoading = false
    }
}
