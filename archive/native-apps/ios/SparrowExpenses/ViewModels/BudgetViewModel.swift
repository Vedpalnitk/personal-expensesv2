//
//  BudgetViewModel.swift
//  SparrowExpenses
//

import Foundation
import SwiftData
import Observation

@Observable
final class BudgetViewModel {
    private var modelContext: ModelContext?

    func configure(with context: ModelContext) {
        self.modelContext = context
    }

    func getCurrentMonthBudget(from budgets: [Budget]) -> Budget? {
        let now = Date()
        let (month, year) = now.monthYear

        return budgets.first { $0.month == month && $0.year == year }
    }

    func calculateBudgetProgress(budget: Budget, expenses: [Expense]) -> Double {
        let (month, year) = (budget.month, budget.year)

        let monthExpenses = expenses.filter { expense in
            let (expMonth, expYear) = expense.date.monthYear
            return expMonth == month && expYear == year
        }

        let totalSpent = monthExpenses.reduce(0) { $0 + $1.amount }
        return min(totalSpent / budget.amount, 1.0)
    }

    func remainingBudget(budget: Budget, expenses: [Expense]) -> Double {
        let (month, year) = (budget.month, budget.year)

        let monthExpenses = expenses.filter { expense in
            let (expMonth, expYear) = expense.date.monthYear
            return expMonth == month && expYear == year
        }

        let totalSpent = monthExpenses.reduce(0) { $0 + $1.amount }
        return max(budget.amount - totalSpent, 0)
    }

    func isOverBudget(budget: Budget, expenses: [Expense]) -> Bool {
        remainingBudget(budget: budget, expenses: expenses) == 0 &&
        calculateBudgetProgress(budget: budget, expenses: expenses) >= 1.0
    }

    func addBudget(amount: Double, month: Int, year: Int, category: Category? = nil) {
        guard let context = modelContext else { return }

        let budget = Budget(
            amount: amount,
            month: month,
            year: year,
            category: category
        )
        context.insert(budget)
    }

    func deleteBudget(_ budget: Budget) {
        guard let context = modelContext else { return }
        context.delete(budget)
    }
}
