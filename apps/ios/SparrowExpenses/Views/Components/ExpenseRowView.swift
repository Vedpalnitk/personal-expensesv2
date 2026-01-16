//
//  ExpenseRowView.swift
//  SparrowExpenses
//

import SwiftUI

struct ExpenseRowView: View {
    let expense: Expense

    var body: some View {
        HStack(spacing: 12) {
            // Category Icon
            Circle()
                .fill(expense.category?.color.opacity(0.15) ?? Color.gray.opacity(0.15))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: expense.category?.icon ?? "dollarsign")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(expense.category?.color ?? .gray)
                }

            // Title and Category
            VStack(alignment: .leading, spacing: 2) {
                Text(expense.title)
                    .font(.body)
                    .fontWeight(.medium)
                    .lineLimit(1)

                if let category = expense.category {
                    Text(category.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            // Amount and Date
            VStack(alignment: .trailing, spacing: 2) {
                Text(expense.amount.asCurrency)
                    .font(.body)
                    .fontWeight(.semibold)

                Text(expense.date.formatted(as: "MMM d"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - V4 Expense Row
struct ExpenseRowViewV4: View {
    let expense: Expense
    let isDarkMode: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Category Icon
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            (expense.category?.color ?? .gray).opacity(isDarkMode ? 0.35 : 0.25),
                            (expense.category?.color ?? .gray).opacity(isDarkMode ? 0.15 : 0.1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 40, height: 40)
                .overlay {
                    Image(systemName: expense.category?.icon ?? "dollarsign")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(expense.category?.color ?? .gray)
                }

            // Title and Category
            VStack(alignment: .leading, spacing: 2) {
                Text(expense.title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))
                    .lineLimit(1)

                if let category = expense.category {
                    Text(category.name)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
                }
            }

            Spacer()

            // Amount and Date
            VStack(alignment: .trailing, spacing: 2) {
                Text(expense.amount.asCurrency)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DesignTokensV4.Colors.foreground(isDarkMode))

                Text(expense.date.formatted(as: "MMM d"))
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(DesignTokensV4.Colors.muted(isDarkMode))
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - V5 Expense Row
struct ExpenseRowViewV5: View {
    let expense: Expense
    let isDarkMode: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Category Icon with V5 styling
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            (expense.category?.color ?? .gray).opacity(isDarkMode ? 0.35 : 0.30),
                            (expense.category?.color ?? .gray).opacity(isDarkMode ? 0.15 : 0.12)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 40, height: 40)
                .overlay {
                    Image(systemName: expense.category?.icon ?? "dollarsign")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(expense.category?.color ?? .gray)
                }

            // Title and Category
            VStack(alignment: .leading, spacing: 2) {
                Text(expense.title)
                    .font(DesignTokensV5.Typography.body)
                    .fontWeight(.medium)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))
                    .lineLimit(1)

                if let category = expense.category {
                    Text(category.name)
                        .font(DesignTokensV5.Typography.labelSmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }
            }

            Spacer()

            // Amount and Date
            VStack(alignment: .trailing, spacing: 2) {
                Text(expense.amount.asCurrency)
                    .font(DesignTokensV5.Typography.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                Text(expense.date.formatted(as: "MMM d"))
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }
        }
        .padding(.vertical, 8)
    }
}

#Preview {
    let expense = Expense(title: "Coffee", amount: 5.50)
    return ExpenseRowView(expense: expense)
        .padding()
}
