import Foundation

struct AccountService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func fetchAccounts(token: String) async throws -> [AccountSummary] {
        let request = APIRequest(path: Endpoints.accounts)
        let response = try await client.send(request, token: token, decode: AccountsResponse.self)
        return response.accounts
    }
}
