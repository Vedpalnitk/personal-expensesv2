//
//  Category.swift
//  SparrowExpenses
//

import Foundation
import SwiftData
import SwiftUI

@Model
final class Category {
    var id: UUID
    var name: String
    var icon: String
    var colorHex: String
    @Relationship(deleteRule: .nullify, inverse: \Expense.category)
    var expenses: [Expense]

    init(
        id: UUID = UUID(),
        name: String,
        icon: String = "folder",
        colorHex: String = "007AFF"
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.colorHex = colorHex
        self.expenses = []
    }

    var color: Color {
        Color(hex: colorHex) ?? .blue
    }

    var totalExpenses: Double {
        expenses.reduce(0) { $0 + $1.amount }
    }
}
