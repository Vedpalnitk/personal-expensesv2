import Foundation

struct BudgetCreatePayload: Encodable {
    let group: String
    let month: String
    let amount: Double
    let currency: String
}

private struct BudgetSaveResponse: Decodable {
    let budget: BudgetRecord
}

struct BudgetService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func fetchBudgets(token: String, month: String, currency: String) async throws -> [BudgetRecord] {
        let request = APIRequest(
            path: Endpoints.budgets,
            queryItems: [
                URLQueryItem(name: "month", value: month),
                URLQueryItem(name: "currency", value: currency),
            ]
        )
        let response = try await client.send(request, token: token, decode: BudgetsResponse.self)
        return response.budgets
    }

    func createBudget(token: String, payload: BudgetCreatePayload) async throws -> BudgetRecord {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.budgets, method: "POST", body: body)
        let response = try await client.send(request, token: token, decode: BudgetSaveResponse.self)
        return response.budget
    }
}
