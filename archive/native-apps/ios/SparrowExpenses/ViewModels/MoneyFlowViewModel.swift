//
//  MoneyFlowViewModel.swift
//  SparrowExpenses
//

import Foundation
import Combine

@MainActor
final class MoneyFlowViewModel: ObservableObject {
    @Published var entries: [APILedgerEntry] = []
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

    func loadMoneyflowData() async {
        isLoading = true
        errorMessage = nil

        do {
            async let ledgerTask = LedgerService.shared.fetchLedger(pageSize: 200)
            async let metadataTask = MetadataService.shared.fetchMetadata()

            let (ledgerResponse, metadataResponse) = try await (ledgerTask, metadataTask)
            entries = ledgerResponse.entries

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
