//
//  ExpenseDetailView.swift
//  SparrowExpenses
//

import SwiftUI
import SwiftData

struct ExpenseDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var expense: Expense

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Amount", value: expense.amount.asCurrency)

                    LabeledContent("Date") {
                        Text(expense.date.formatted(date: .long, time: .omitted))
                    }

                    if let category = expense.category {
                        LabeledContent("Category") {
                            Label(category.name, systemImage: category.icon)
                                .foregroundStyle(category.color)
                        }
                    }
                }

                if !expense.note.isEmpty {
                    Section("Note") {
                        Text(expense.note)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(expense.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    let expense = Expense(title: "Coffee", amount: 5.50, note: "Morning coffee at Starbucks")
    return ExpenseDetailView(expense: expense)
        .modelContainer(for: Expense.self, inMemory: true)
}
