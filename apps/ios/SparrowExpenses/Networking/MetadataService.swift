//
//  MetadataService.swift
//  SparrowExpenses
//
//  Service for fetching metadata (categories, accounts, currencies)
//

import Foundation

actor MetadataService {
    static let shared = MetadataService()

    private let client = APIClient.shared

    private init() {}

    // MARK: - Metadata

    /// Fetch all metadata (categories, accounts, currencies)
    func fetchMetadata() async throws -> MetadataResponse {
        return try await client.request(
            endpoint: "/metadata",
            method: .GET
        )
    }

    /// Fetch expense categories only
    func fetchExpenseCategories() async throws -> [APIExpenseCategory] {
        let metadata = try await fetchMetadata()
        return metadata.categories?.expense ?? []
    }

    /// Fetch income categories only
    func fetchIncomeCategories() async throws -> [APITransactionCategory] {
        let metadata = try await fetchMetadata()
        return metadata.categories?.income ?? []
    }

    /// Fetch category groups
    func fetchCategoryGroups() async throws -> [APICategoryGroup] {
        let metadata = try await fetchMetadata()
        return metadata.categoryGroups ?? []
    }
}

// MARK: - Budget Service

actor BudgetService {
    static let shared = BudgetService()

    private let client = APIClient.shared

    private init() {}

    /// Fetch budgets for a specific month
    func fetchBudgets(month: Int, year: Int, currency: Currency) async throws -> BudgetsResponse {
        let queryItems = [
            URLQueryItem(name: "month", value: "\(year)-\(String(format: "%02d", month))"),
            URLQueryItem(name: "currency", value: currency.rawValue)
        ]

        return try await client.request(
            endpoint: "/budgets",
            method: .GET,
            queryItems: queryItems
        )
    }

    /// Create or update a budget
    func createBudget(
        categoryGroupId: String,
        amount: Double,
        currency: Currency,
        month: Int,
        year: Int
    ) async throws -> APIBudget {
        let request = CreateBudgetRequest(
            categoryGroupId: categoryGroupId,
            amount: amount,
            currency: currency.rawValue,
            month: month,
            year: year
        )

        struct CreateBudgetResponse: Codable {
            let budget: APIBudget
        }

        let response: CreateBudgetResponse = try await client.request(
            endpoint: "/budgets",
            method: .POST,
            body: request
        )

        return response.budget
    }

    /// Delete a budget
    func deleteBudget(id: String) async throws {
        struct DeleteRequest: Codable {
            let id: String
        }

        try await client.requestVoid(
            endpoint: "/budgets",
            method: .DELETE,
            body: DeleteRequest(id: id)
        )
    }
}

// MARK: - Account Service

actor AccountService {
    static let shared = AccountService()

    private let client = APIClient.shared

    private init() {}

    /// Fetch all accounts
    func fetchAccounts() async throws -> AccountsResponse {
        return try await client.request(
            endpoint: "/accounts",
            method: .GET
        )
    }

    /// Create a new account
    func createAccount(
        name: String,
        category: AccountCategory,
        currency: Currency,
        initialBalance: Double? = nil
    ) async throws -> APIAccount {
        let request = CreateAccountRequest(
            name: name,
            category: category.rawValue,
            currency: currency.rawValue,
            initialBalance: initialBalance
        )

        struct CreateAccountResponse: Codable {
            let account: APIAccount
        }

        let response: CreateAccountResponse = try await client.request(
            endpoint: "/accounts",
            method: .POST,
            body: request
        )

        return response.account
    }

    /// Transfer between accounts
    func transfer(
        fromAccountId: String,
        toAccountId: String,
        amount: Double,
        description: String? = nil,
        date: Date,
        recurrence: Recurrence = .NONE,
        recurrenceEndDate: Date? = nil,
        recurrenceCount: Int? = nil
    ) async throws {
        let formatter = ISO8601DateFormatter()

        let request = TransferRequest(
            fromAccountId: fromAccountId,
            toAccountId: toAccountId,
            amount: amount,
            description: description,
            date: formatter.string(from: date),
            recurrence: recurrence == .NONE ? nil : recurrence.rawValue,
            recurrenceEndDate: recurrenceEndDate.map { formatter.string(from: $0) },
            recurrenceCount: recurrenceCount
        )

        try await client.requestVoid(
            endpoint: "/transfers",
            method: .POST,
            body: request
        )
    }

    /// Delete an account
    func deleteAccount(id: String) async throws {
        struct DeleteRequest: Codable {
            let id: String
        }

        try await client.requestVoid(
            endpoint: "/accounts",
            method: .DELETE,
            body: DeleteRequest(id: id)
        )
    }
}

// MARK: - Goal Service

actor GoalService {
    static let shared = GoalService()

    private let client = APIClient.shared

    private init() {}

    /// Fetch all goals
    func fetchGoals() async throws -> GoalsResponse {
        return try await client.request(
            endpoint: "/goals",
            method: .GET
        )
    }

    /// Create a new goal
    func createGoal(
        name: String,
        targetAmount: Double,
        currency: Currency,
        targetDate: Date? = nil,
        notes: String? = nil
    ) async throws -> APIGoal {
        let formatter = ISO8601DateFormatter()

        let request = CreateGoalRequest(
            name: name,
            targetAmount: targetAmount,
            currency: currency.rawValue,
            targetDate: targetDate.map { formatter.string(from: $0) },
            notes: notes
        )

        struct CreateGoalResponse: Codable {
            let goal: APIGoal
        }

        let response: CreateGoalResponse = try await client.request(
            endpoint: "/goals",
            method: .POST,
            body: request
        )

        return response.goal
    }

    /// Update a goal
    func updateGoal(
        id: String,
        name: String? = nil,
        targetAmount: Double? = nil,
        currentAmount: Double? = nil,
        targetDate: Date? = nil,
        status: GoalStatus? = nil,
        notes: String? = nil
    ) async throws -> APIGoal {
        let formatter = ISO8601DateFormatter()

        let request = UpdateGoalRequest(
            name: name,
            targetAmount: targetAmount,
            currentAmount: currentAmount,
            targetDate: targetDate.map { formatter.string(from: $0) },
            status: status?.rawValue,
            notes: notes
        )

        struct UpdateGoalResponse: Codable {
            let goal: APIGoal
        }

        let response: UpdateGoalResponse = try await client.request(
            endpoint: "/goals/\(id)",
            method: .PUT,
            body: request
        )

        return response.goal
    }

    /// Delete a goal
    func deleteGoal(id: String) async throws {
        try await client.requestVoid(
            endpoint: "/goals/\(id)",
            method: .DELETE
        )
    }
}

// MARK: - Ledger Service

actor LedgerService {
    static let shared = LedgerService()

    private let client = APIClient.shared

    private init() {}

    /// Fetch unified ledger entries
    func fetchLedger(
        page: Int = 1,
        pageSize: Int = 50,
        type: LedgerEntryType? = nil,
        startDate: Date? = nil,
        endDate: Date? = nil
    ) async throws -> LedgerResponse {
        var queryItems = [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "pageSize", value: String(pageSize))
        ]

        if let type = type {
            queryItems.append(URLQueryItem(name: "type", value: type.rawValue))
        }

        let formatter = ISO8601DateFormatter()
        if let startDate = startDate {
            queryItems.append(URLQueryItem(name: "startDate", value: formatter.string(from: startDate)))
        }
        if let endDate = endDate {
            queryItems.append(URLQueryItem(name: "endDate", value: formatter.string(from: endDate)))
        }

        return try await client.request(
            endpoint: "/ledger",
            method: .GET,
            queryItems: queryItems
        )
    }

    /// Delete a ledger entry
    func deleteLedgerEntry(id: String, type: LedgerEntryType) async throws {
        struct DeleteRequest: Codable {
            let id: String
            let type: String
        }

        try await client.requestVoid(
            endpoint: "/ledger",
            method: .DELETE,
            body: DeleteRequest(id: id, type: type.rawValue)
        )
    }
}
