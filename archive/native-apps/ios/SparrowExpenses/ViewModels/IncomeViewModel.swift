//
//  IncomeViewModel.swift
//  SparrowExpenses
//

import Foundation
import SwiftUI
import Combine

@MainActor
final class IncomeViewModel: ObservableObject {
    @Published var incomes: [APIIncome] = []
    @Published var accounts: [APIAccount] = []
    @Published var incomeCategories: [APITransactionCategory] = []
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

    func loadIncomeData() async {
        isLoading = true
        errorMessage = nil

        do {
            async let incomeTask = IncomeService.shared.fetchIncome()
            async let metadataTask = MetadataService.shared.fetchMetadata()

            let (incomeResponse, metadataResponse) = try await (incomeTask, metadataTask)

            incomes = incomeResponse.income
            accounts = metadataResponse.accounts ?? []
            incomeCategories = metadataResponse.categories?.income ?? []

            if let currencies = metadataResponse.currencies {
                primaryCurrency = currencies.primary
                secondaryCurrency = currencies.secondary
            }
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
