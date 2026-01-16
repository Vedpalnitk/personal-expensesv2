//
//  APIModels.swift
//  SparrowExpenses
//
//  Codable models matching the API responses
//

import Foundation
import SwiftUI

// MARK: - Enums

enum Currency: String, Codable, CaseIterable, Identifiable {
    case USD, INR, EUR, GBP, SGD

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .USD: return "$"
        case .INR: return "₹"
        case .EUR: return "€"
        case .GBP: return "£"
        case .SGD: return "S$"
        }
    }
}

enum UserRole: String, Codable {
    case OWNER, ADMIN, MEMBER
}

enum FolioRole: String, Codable {
    case OWNER, MEMBER
}

enum AccountCategory: String, Codable, CaseIterable {
    case SAVINGS, DEPOSIT, INVESTMENT, CREDIT_CARD

    var displayName: String {
        switch self {
        case .SAVINGS: return "Savings"
        case .DEPOSIT: return "Deposit"
        case .INVESTMENT: return "Investment"
        case .CREDIT_CARD: return "Credit Card"
        }
    }
}

enum Recurrence: String, Codable, CaseIterable {
    case NONE, WEEKLY, MONTHLY, QUARTERLY, YEARLY

    var displayName: String {
        switch self {
        case .NONE: return "None"
        case .WEEKLY: return "Weekly"
        case .MONTHLY: return "Monthly"
        case .QUARTERLY: return "Quarterly"
        case .YEARLY: return "Yearly"
        }
    }
}

enum GoalStatus: String, Codable {
    case NOT_STARTED, IN_PROGRESS, ACHIEVED, ABANDONED

    var displayName: String {
        switch self {
        case .NOT_STARTED: return "Not Started"
        case .IN_PROGRESS: return "In Progress"
        case .ACHIEVED: return "Achieved"
        case .ABANDONED: return "Abandoned"
        }
    }
}

enum LedgerEntryType: String, Codable {
    case EXPENSE, INCOME, INVESTMENT, TRANSFER
}

enum TransactionType: String, Codable {
    case DEBIT, CREDIT, TRANSFER_OUT, TRANSFER_IN
}

// MARK: - User & Auth

struct User: Codable, Identifiable {
    let id: String
    let email: String
    let name: String?
    let avatarUrl: String?
    let role: UserRole
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, email, name, avatarUrl, role, createdAt
    }
}

struct Folio: Codable, Identifiable {
    let id: String
    let name: String
    let role: FolioRole?
}

struct UserSettings: Codable {
    let primaryCurrency: Currency
    let secondaryCurrency: Currency?
}

// MARK: - Auth Requests/Responses

struct LoginRequest: Codable {
    let email: String
    let password: String
}

struct LoginResponse: Codable {
    let user: User
    let token: String?

    // Handle the case where token might come from cookie
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        user = try container.decode(User.self, forKey: .user)
        token = try container.decodeIfPresent(String.self, forKey: .token)
    }

    enum CodingKeys: String, CodingKey {
        case user, token
    }
}

struct MeResponse: Codable {
    let user: User
    let activeFolio: Folio?
    let settings: UserSettings?
}

// MARK: - Expense

struct APIExpense: Codable, Identifiable {
    let id: String
    let description: String
    let amount: Double
    let currency: Currency
    let date: Date
    let categoryId: String?
    let category: APIExpenseCategory?
    let accountId: String?
    let goalId: String?
    let attachmentKeys: [String]?
    let attachmentUrl: String?
    let recurrence: Recurrence?
    let recurrenceEndDate: Date?
    let recurrenceCount: Int?
    let createdAt: Date?
    let updatedAt: Date?
}

struct APIExpenseCategory: Codable, Identifiable {
    let id: String
    let name: String
    let icon: String?
    let color: String?
    let groupId: String?
    let groupName: String?

    var swiftUIColor: Color {
        guard let hex = color else { return .gray }
        return Color(hex: hex) ?? .gray
    }
}

struct CreateExpenseRequest: Codable {
    let description: String
    let amount: Double
    let currency: String
    let date: String // ISO 8601 string
    let categoryId: String?
    let accountId: String?
    let goalId: String?
    let recurrence: String?
    let recurrenceEndDate: String?
    let recurrenceCount: Int?
}

struct UpdateExpenseRequest: Codable {
    let id: String
    let description: String?
    let amount: Double?
    let currency: String?
    let date: String?
    let categoryId: String?
    let accountId: String?
    let goalId: String?
}

struct ExpensesResponse: Codable {
    let expenses: [APIExpense]
    let categories: [APIExpenseCategory]?
}

// MARK: - Income

struct APIIncome: Codable, Identifiable {
    let id: String
    let description: String
    let amount: Double
    let currency: Currency
    let date: Date
    let categoryId: String?
    let category: APITransactionCategory?
    let accountId: String?
    let recurrence: Recurrence?
    let createdAt: Date?
}

struct APITransactionCategory: Codable, Identifiable {
    let id: String
    let name: String
    let type: String // "INCOME" or "EXPENSE"
    let isSystem: Bool?
}

struct CreateIncomeRequest: Codable {
    let description: String
    let amount: Double
    let currency: String
    let date: String
    let categoryId: String?
    let accountId: String?
    let recurrence: String?
    let recurrenceEndDate: String?
    let recurrenceCount: Int?
}

struct IncomeResponse: Codable {
    let income: [APIIncome]
    let categories: [APITransactionCategory]?
}

// MARK: - Account

struct APIAccount: Codable, Identifiable {
    let id: String
    let name: String
    let category: AccountCategory
    let currency: Currency
    let balance: Double?
    let recentTransactions: [APIAccountTransaction]?
}

struct APIAccountTransaction: Codable, Identifiable {
    let id: String
    let type: TransactionType
    let amount: Double
    let description: String?
    let date: Date
    let balanceAfter: Double?
}

struct CreateAccountRequest: Codable {
    let name: String
    let category: String
    let currency: String
    let initialBalance: Double?
}

struct TransferRequest: Codable {
    let fromAccountId: String
    let toAccountId: String
    let amount: Double
    let description: String?
    let date: String
    let recurrence: String?
    let recurrenceEndDate: String?
    let recurrenceCount: Int?
}

struct AccountsResponse: Codable {
    let accounts: [APIAccount]
}

// MARK: - Budget

struct APIBudget: Codable, Identifiable {
    let id: String
    let categoryGroupId: String
    let categoryGroupName: String?
    let amount: Double
    let currency: Currency
    let month: Int
    let year: Int
    let spent: Double?
}

struct CreateBudgetRequest: Codable {
    let categoryGroupId: String
    let amount: Double
    let currency: String
    let month: Int
    let year: Int
}

struct BudgetsResponse: Codable {
    let budgets: [APIBudget]
    let categoryGroups: [APICategoryGroup]?
}

struct APICategoryGroup: Codable, Identifiable {
    let id: String
    let name: String
}

// MARK: - Goal

struct APIGoal: Codable, Identifiable {
    let id: String
    let name: String
    let targetAmount: Double
    let currentAmount: Double
    let currency: Currency
    let targetDate: Date?
    let status: GoalStatus
    let notes: String?
    let createdAt: Date?
}

struct CreateGoalRequest: Codable {
    let name: String
    let targetAmount: Double
    let currency: String
    let targetDate: String?
    let notes: String?
}

struct UpdateGoalRequest: Codable {
    let name: String?
    let targetAmount: Double?
    let currentAmount: Double?
    let targetDate: String?
    let status: String?
    let notes: String?
}

struct GoalsResponse: Codable {
    let goals: [APIGoal]
}

// MARK: - Ledger

struct APILedgerEntry: Codable, Identifiable {
    let id: String
    let type: LedgerEntryType
    let description: String
    let amount: Double
    let currency: Currency
    let date: Date
    let categoryName: String?
    let accountName: String?
    let expenseId: String?
    let incomeId: String?
    let investmentId: String?
    let transferId: String?
}

struct LedgerResponse: Codable {
    let entries: [APILedgerEntry]
    let pagination: LedgerPagination?
}

struct LedgerPagination: Codable {
    let page: Int
    let pageSize: Int
    let total: Int
    let hasMore: Bool
}

// MARK: - Metadata

struct MetadataResponse: Codable {
    let categories: MetadataCategories?
    let categoryGroups: [APICategoryGroup]?
    let accounts: [APIAccount]?
    let currencies: MetadataCurrencies?
}

struct MetadataCategories: Codable {
    let expense: [APIExpenseCategory]?
    let income: [APITransactionCategory]?
}

struct MetadataCurrencies: Codable {
    let primary: Currency
    let secondary: Currency?
    let available: [Currency]?
}
