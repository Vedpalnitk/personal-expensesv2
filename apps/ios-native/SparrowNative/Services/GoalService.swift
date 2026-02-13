import Foundation

struct GoalCreatePayload: Encodable {
    let name: String
    let description: String?
    let type: String
    let status: String
    let currency: String
    let targetAmount: Double
    let currentAmount: Double
    let targetDate: String?
    let priority: Int
    let notes: String?
    let attachments: [String]
}

struct GoalUpdatePayload: Encodable {
    let name: String?
    let description: String?
    let type: String?
    let status: String?
    let currency: String?
    let targetAmount: Double?
    let currentAmount: Double?
    let targetDate: String?
    let priority: Int?
    let completedDate: String?
    let notes: String?
    let attachments: [String]?
}

private struct GoalSaveResponse: Decodable {
    let goal: GoalRecord
}

struct GoalService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func fetchGoals(token: String) async throws -> [GoalRecord] {
        let request = APIRequest(path: Endpoints.goals)
        let response = try await client.send(request, token: token, decode: GoalsResponse.self)
        return response.goals
    }

    func createGoal(token: String, payload: GoalCreatePayload) async throws -> GoalRecord {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.goals, method: "POST", body: body)
        let response = try await client.send(request, token: token, decode: GoalSaveResponse.self)
        return response.goal
    }

    func updateGoal(token: String, id: String, payload: GoalUpdatePayload) async throws -> GoalRecord {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.goal(id), method: "PUT", body: body)
        let response = try await client.send(request, token: token, decode: GoalSaveResponse.self)
        return response.goal
    }
}
