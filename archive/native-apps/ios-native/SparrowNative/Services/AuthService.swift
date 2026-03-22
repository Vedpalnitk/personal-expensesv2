import Foundation

struct AuthSession {
    let user: SessionUser
    let token: String
}

struct AuthService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func login(email: String, password: String) async throws -> AuthSession {
        let payload = LoginPayload(email: email, password: password)
        let body = try JSONEncoder().encode(payload)
        let request = APIRequest(path: Endpoints.authLogin, method: "POST", body: body)
        let response = try await client.send(request, decode: LoginResponse.self)
        return AuthSession(user: response.user, token: response.token)
    }

    func me(token: String) async throws -> MeResponse {
        let request = APIRequest(path: Endpoints.authMe)
        return try await client.send(request, token: token, decode: MeResponse.self)
    }

    func logout(token: String) async throws {
        let request = APIRequest(path: Endpoints.authLogout, method: "POST")
        _ = try await client.send(request, token: token, decode: [String: Bool].self)
    }
}
