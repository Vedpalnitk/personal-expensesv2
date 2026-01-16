//
//  Budget.swift
//  SparrowExpenses
//

import Foundation
import SwiftData

@Model
final class Budget {
    var id: UUID
    var amount: Double
    var month: Int
    var year: Int
    var category: Category?

    init(
        id: UUID = UUID(),
        amount: Double,
        month: Int,
        year: Int,
        category: Category? = nil
    ) {
        self.id = id
        self.amount = amount
        self.month = month
        self.year = year
        self.category = category
    }

    var periodString: String {
        let dateComponents = DateComponents(year: year, month: month)
        let date = Calendar.current.date(from: dateComponents) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }
}
