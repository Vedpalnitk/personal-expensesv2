import Foundation

enum LedgerServiceError: Error {
    case missingUpdatedEntry
}

enum RecurrenceValue: String, CaseIterable, Identifiable, Codable {
    case none = "NONE"
    case weekly = "WEEKLY"
    case monthly = "MONTHLY"
    case quarterly = "QUARTERLY"
    case yearly = "YEARLY"

    var id: String { rawValue }
}

struct MetadataCategory: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let kind: String
    let isSystem: Bool?
    let slug: String?
    let isActive: Bool?
}

private struct MetadataCategoryBucket: Decodable {
    let income: [MetadataCategory]
    let expense: [MetadataCategory]
}

private struct MetadataResponse: Decodable {
    let categories: MetadataCategoryBucket
}

struct MetadataCategorySet {
    let income: [MetadataCategory]
    let expense: [MetadataCategory]
}

struct CreateExpensePayload: Encodable {
    let date: String
    let description: String
    let category: String
    let amount: Double
    let notes: String?
    let accountId: String?
    let recurrence: RecurrenceValue
}

struct CreateIncomePayload: Encodable {
    let amount: Double
    let currency: String
    let categoryId: String
    let accountId: String?
    let receivedDate: String
    let description: String
    let notes: String?
    let recurrence: RecurrenceValue
}

struct CreateInvestmentPayload: Encodable {
    let date: String
    let accountId: String?
    let amount: Double
    let description: String
    let note: String?
    let currency: String
    let recurrence: RecurrenceValue
}

struct CreateTransferPayload: Encodable {
    let fromAccountId: String
    let toAccountId: String
    let amount: Double
    let date: String
    let reference: String?
    let description: String?
    let recurrence: RecurrenceValue
}

struct CreateRemittancePayload: Encodable {
    let fromAccountId: String
    let toAccountId: String
    let debitAmount: Double
    let creditAmount: Double
    let date: String
    let reference: String?
    let recurrence: RecurrenceValue
}

struct LedgerUpdatePayload: Encodable {
    let id: String
    let entryType: String?
    let date: String
    let description: String
    let category: String
    let amount: Double
    let notes: String?

    enum CodingKeys: String, CodingKey {
        case id
        case entryType
        case date
        case description
        case category
        case amount
        case notes
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        if let entryType {
            try container.encode(entryType, forKey: .entryType)
        }
        try container.encode(date, forKey: .date)
        try container.encode(description, forKey: .description)
        try container.encode(category, forKey: .category)
        try container.encode(amount, forKey: .amount)
        if let notes {
            try container.encode(notes, forKey: .notes)
        } else {
            try container.encodeNil(forKey: .notes)
        }
    }
}

private struct LedgerUpdateResponse: Decodable {
    let entry: LedgerEntry?
}

private struct CreateExpenseResponse: Decodable {
    let expense: ExpenseEcho?
}

private struct ExpenseEcho: Decodable {
    let id: String
}

private struct CreateIncomeResponse: Decodable {
    let income: IncomeEcho?
}

private struct IncomeEcho: Decodable {
    let id: String
}

private struct CreateInvestmentResponse: Decodable {
    let investment: InvestmentEcho?
}

private struct InvestmentEcho: Decodable {
    let id: String
}

private struct CreateTransferResponse: Decodable {
    let transferGroup: String?
}

private struct CreateRemittanceResponse: Decodable {
    let transferGroup: String?
}

struct LedgerService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func fetchLedger(token: String) async throws -> [LedgerEntry] {
        let request = APIRequest(path: Endpoints.ledger)
        let response = try await client.send(request, token: token, decode: LedgerResponse.self)
        return response.entries
    }

    func updateLedgerEntry(token: String, payload: LedgerUpdatePayload) async throws -> LedgerEntry {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.ledger, method: "PATCH", body: body)
        let response = try await client.send(request, token: token, decode: LedgerUpdateResponse.self)
        guard let entry = response.entry else {
            throw LedgerServiceError.missingUpdatedEntry
        }
        return entry
    }

    func fetchMetadataCategories(token: String) async throws -> MetadataCategorySet {
        let request = APIRequest(path: Endpoints.metadata)
        let response = try await client.send(request, token: token, decode: MetadataResponse.self)
        return MetadataCategorySet(income: response.categories.income, expense: response.categories.expense)
    }

    func createExpense(token: String, payload: CreateExpensePayload) async throws {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.expenses, method: "POST", body: body)
        _ = try await client.send(request, token: token, decode: CreateExpenseResponse.self)
    }

    func createIncome(token: String, payload: CreateIncomePayload) async throws {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.income, method: "POST", body: body)
        _ = try await client.send(request, token: token, decode: CreateIncomeResponse.self)
    }

    func createInvestment(token: String, payload: CreateInvestmentPayload) async throws {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.investments, method: "POST", body: body)
        _ = try await client.send(request, token: token, decode: CreateInvestmentResponse.self)
    }

    func createTransfer(token: String, payload: CreateTransferPayload) async throws {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.transfers, method: "POST", body: body)
        _ = try await client.send(request, token: token, decode: CreateTransferResponse.self)
    }

    func createRemittance(token: String, payload: CreateRemittancePayload) async throws {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.remittances, method: "POST", body: body)
        _ = try await client.send(request, token: token, decode: CreateRemittanceResponse.self)
    }
}
