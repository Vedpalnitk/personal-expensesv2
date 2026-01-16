//
//  ExpenseViewModel.swift
//  SparrowExpenses
//

import Foundation
import SwiftData
import Observation

@Observable
final class ExpenseViewModel {
    private var modelContext: ModelContext?

    var searchText = ""
    var selectedCategory: Category?
    var dateRange: DateRange = .all

    enum DateRange {
        case today
        case week
        case month
        case year
        case all
    }

    func configure(with context: ModelContext) {
        self.modelContext = context
    }

    func addExpense(title: String, amount: Double, date: Date, note: String, category: Category?) {
        guard let context = modelContext else { return }

        let expense = Expense(
            title: title,
            amount: amount,
            date: date,
            note: note,
            category: category
        )
        context.insert(expense)
    }

    func deleteExpense(_ expense: Expense) {
        guard let context = modelContext else { return }
        context.delete(expense)
    }

    func filterExpenses(_ expenses: [Expense]) -> [Expense] {
        var filtered = expenses

        // Filter by search text
        if !searchText.isEmpty {
            filtered = filtered.filter { expense in
                expense.title.localizedCaseInsensitiveContains(searchText) ||
                expense.category?.name.localizedCaseInsensitiveContains(searchText) == true
            }
        }

        // Filter by category
        if let category = selectedCategory {
            filtered = filtered.filter { $0.category?.id == category.id }
        }

        // Filter by date range
        filtered = filterByDateRange(filtered)

        return filtered
    }

    private func filterByDateRange(_ expenses: [Expense]) -> [Expense] {
        let now = Date()
        let calendar = Calendar.current

        switch dateRange {
        case .today:
            let startOfDay = calendar.startOfDay(for: now)
            return expenses.filter { $0.date >= startOfDay }

        case .week:
            guard let startOfWeek = calendar.date(byAdding: .day, value: -7, to: now) else {
                return expenses
            }
            return expenses.filter { $0.date >= startOfWeek }

        case .month:
            guard let startOfMonth = calendar.date(byAdding: .month, value: -1, to: now) else {
                return expenses
            }
            return expenses.filter { $0.date >= startOfMonth }

        case .year:
            guard let startOfYear = calendar.date(byAdding: .year, value: -1, to: now) else {
                return expenses
            }
            return expenses.filter { $0.date >= startOfYear }

        case .all:
            return expenses
        }
    }

    func totalAmount(for expenses: [Expense]) -> Double {
        expenses.reduce(0) { $0 + $1.amount }
    }

    func expensesByCategory(_ expenses: [Expense]) -> [(Category, Double, Int)] {
        var categoryTotals: [UUID: (Category, Double, Int)] = [:]

        for expense in expenses {
            guard let category = expense.category else { continue }

            if let existing = categoryTotals[category.id] {
                categoryTotals[category.id] = (category, existing.1 + expense.amount, existing.2 + 1)
            } else {
                categoryTotals[category.id] = (category, expense.amount, 1)
            }
        }

        return categoryTotals.values.sorted { $0.1 > $1.1 }
    }
}
