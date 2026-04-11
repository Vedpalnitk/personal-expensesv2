import Foundation

struct IngestionService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func submit(token: String, payload: IngestionRequestPayload) async throws -> IngestionResponse {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.imports, method: "POST", body: body)
        return try await client.send(request, token: token, decode: IngestionResponse.self)
    }
}
