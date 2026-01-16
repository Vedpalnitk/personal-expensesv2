//
//  ExpenseService.swift
//  SparrowExpenses
//
//  Service for expense-related API operations
//

import Foundation

actor ExpenseService {
    static let shared = ExpenseService()

    private let client = APIClient.shared

    private init() {}

    // MARK: - Fetch

    /// Fetch all expenses for active folio
    func fetchExpenses() async throws -> ExpensesResponse {
        return try await client.request(
            endpoint: "/expenses",
            method: .GET
        )
    }

    /// Fetch expenses with filters
    func fetchExpenses(
        startDate: Date? = nil,
        endDate: Date? = nil,
        categoryId: String? = nil,
        limit: Int? = nil
    ) async throws -> ExpensesResponse {
        var queryItems: [URLQueryItem] = []

        if let startDate = startDate {
            queryItems.append(URLQueryItem(name: "startDate", value: ISO8601DateFormatter().string(from: startDate)))
        }
        if let endDate = endDate {
            queryItems.append(URLQueryItem(name: "endDate", value: ISO8601DateFormatter().string(from: endDate)))
        }
        if let categoryId = categoryId {
            queryItems.append(URLQueryItem(name: "categoryId", value: categoryId))
        }
        if let limit = limit {
            queryItems.append(URLQueryItem(name: "limit", value: String(limit)))
        }

        return try await client.request(
            endpoint: "/expenses",
            method: .GET,
            queryItems: queryItems.isEmpty ? nil : queryItems
        )
    }

    // MARK: - Create

    /// Create a new expense
    func createExpense(
        description: String,
        amount: Double,
        currency: Currency,
        date: Date,
        categoryId: String? = nil,
        accountId: String? = nil,
        goalId: String? = nil,
        recurrence: Recurrence = .NONE,
        recurrenceEndDate: Date? = nil,
        recurrenceCount: Int? = nil
    ) async throws -> APIExpense {
        let formatter = ISO8601DateFormatter()

        let request = CreateExpenseRequest(
            description: description,
            amount: amount,
            currency: currency.rawValue,
            date: formatter.string(from: date),
            categoryId: categoryId,
            accountId: accountId,
            goalId: goalId,
            recurrence: recurrence == .NONE ? nil : recurrence.rawValue,
            recurrenceEndDate: recurrenceEndDate.map { formatter.string(from: $0) },
            recurrenceCount: recurrenceCount
        )

        struct CreateExpenseResponse: Codable {
            let expense: APIExpense
        }

        let response: CreateExpenseResponse = try await client.request(
            endpoint: "/expenses",
            method: .POST,
            body: request
        )

        return response.expense
    }

    // MARK: - Update

    /// Update an existing expense
    func updateExpense(
        id: String,
        description: String? = nil,
        amount: Double? = nil,
        currency: Currency? = nil,
        date: Date? = nil,
        categoryId: String? = nil,
        accountId: String? = nil,
        goalId: String? = nil
    ) async throws -> APIExpense {
        let formatter = ISO8601DateFormatter()

        let request = UpdateExpenseRequest(
            id: id,
            description: description,
            amount: amount,
            currency: currency?.rawValue,
            date: date.map { formatter.string(from: $0) },
            categoryId: categoryId,
            accountId: accountId,
            goalId: goalId
        )

        struct UpdateExpenseResponse: Codable {
            let expense: APIExpense
        }

        let response: UpdateExpenseResponse = try await client.request(
            endpoint: "/expenses",
            method: .PATCH,
            body: request
        )

        return response.expense
    }

    // MARK: - Delete

    /// Delete an expense (via ledger endpoint)
    func deleteExpense(id: String) async throws {
        struct DeleteRequest: Codable {
            let id: String
            let type: String
        }

        let request = DeleteRequest(id: id, type: "EXPENSE")

        try await client.requestVoid(
            endpoint: "/ledger",
            method: .DELETE,
            body: request
        )
    }
}

// MARK: - Income Service

actor IncomeService {
    static let shared = IncomeService()

    private let client = APIClient.shared

    private init() {}

    /// Fetch all income for active folio
    func fetchIncome() async throws -> IncomeResponse {
        return try await client.request(
            endpoint: "/income",
            method: .GET
        )
    }

    /// Create a new income entry
    func createIncome(
        description: String,
        amount: Double,
        currency: Currency,
        date: Date,
        categoryId: String? = nil,
        accountId: String? = nil,
        recurrence: Recurrence = .NONE,
        recurrenceEndDate: Date? = nil,
        recurrenceCount: Int? = nil
    ) async throws -> APIIncome {
        let formatter = ISO8601DateFormatter()

        let request = CreateIncomeRequest(
            description: description,
            amount: amount,
            currency: currency.rawValue,
            date: formatter.string(from: date),
            categoryId: categoryId,
            accountId: accountId,
            recurrence: recurrence == .NONE ? nil : recurrence.rawValue,
            recurrenceEndDate: recurrenceEndDate.map { formatter.string(from: $0) },
            recurrenceCount: recurrenceCount
        )

        struct CreateIncomeResponse: Codable {
            let income: APIIncome
        }

        let response: CreateIncomeResponse = try await client.request(
            endpoint: "/income",
            method: .POST,
            body: request
        )

        return response.income
    }

    /// Delete an income entry
    func deleteIncome(id: String) async throws {
        struct DeleteRequest: Codable {
            let id: String
        }

        try await client.requestVoid(
            endpoint: "/income",
            method: .DELETE,
            body: DeleteRequest(id: id)
        )
    }
}
