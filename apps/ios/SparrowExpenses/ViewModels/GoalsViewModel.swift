//
//  GoalsViewModel.swift
//  SparrowExpenses
//

import Foundation
import SwiftUI
import Combine

@MainActor
final class GoalsViewModel: ObservableObject {
    @Published var goals: [APIGoal] = []
    @Published var primaryCurrency: Currency = .USD
    @Published var secondaryCurrency: Currency?

    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isSavingGoal = false
    @Published var saveErrorMessage: String?

    var preferredCurrencies: [Currency] {
        var currencies = [primaryCurrency]
        if let secondaryCurrency, secondaryCurrency != primaryCurrency {
            currencies.append(secondaryCurrency)
        }
        return currencies
    }

    func loadGoalsData() async {
        isLoading = true
        errorMessage = nil

        do {
            async let goalsTask = GoalService.shared.fetchGoals()
            async let metadataTask = MetadataService.shared.fetchMetadata()

            let (goalsResponse, metadataResponse) = try await (goalsTask, metadataTask)

            goals = goalsResponse.goals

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

    func createGoal(
        name: String,
        targetAmount: Double,
        currency: Currency,
        targetDate: Date?,
        notes: String?
    ) async -> Bool {
        isSavingGoal = true
        saveErrorMessage = nil

        do {
            let goal = try await GoalService.shared.createGoal(
                name: name,
                targetAmount: targetAmount,
                currency: currency,
                targetDate: targetDate,
                notes: notes
            )
            goals.insert(goal, at: 0)
            isSavingGoal = false
            return true
        } catch let error as APIError {
            switch error {
            case .unauthorized:
                saveErrorMessage = "Session expired. Please log in again."
                AuthManager.shared.clearSession()
            case .networkError(let underlying):
                saveErrorMessage = "Network error: \(underlying.localizedDescription)"
            case .decodingError(let underlying):
                saveErrorMessage = "Data error: \(underlying.localizedDescription)"
            case .serverError(let message):
                saveErrorMessage = "Server error: \(message)"
            default:
                saveErrorMessage = "Error: \(error)"
            }
        } catch {
            saveErrorMessage = "Unexpected error: \(error.localizedDescription)"
        }

        isSavingGoal = false
        return false
    }
}
