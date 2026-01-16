//
//  Expense.swift
//  SparrowExpenses
//

import Foundation
import SwiftData

@Model
final class Expense {
    var id: UUID
    var title: String
    var amount: Double
    var date: Date
    var note: String
    var category: Category?

    init(
        id: UUID = UUID(),
        title: String,
        amount: Double,
        date: Date = .now,
        note: String = "",
        category: Category? = nil
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.date = date
        self.note = note
        self.category = category
    }
}
