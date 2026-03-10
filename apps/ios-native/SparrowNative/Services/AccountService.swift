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

    func createAccount(token: String, payload: CreateAccountPayload) async throws -> AccountSummary {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.accounts, method: "POST", body: body)
        let response = try await client.send(request, token: token, decode: CreateAccountResponse.self)
        return response.account
    }

    func updateAccount(token: String, payload: UpdateAccountPayload) async throws -> AccountSummary {
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.accounts, method: "PUT", body: body)
        let response = try await client.send(request, token: token, decode: UpdateAccountResponse.self)
        return response.account
    }

    func deleteAccount(token: String, id: String) async throws {
        let body = try JSONEncoder().encode(DeleteAccountPayload(id: id))
        let request = APIRequest(path: Endpoints.accounts, method: "DELETE", body: body)
        _ = try await client.send(request, token: token, decode: SettingsMutationResponse.self)
    }
}
