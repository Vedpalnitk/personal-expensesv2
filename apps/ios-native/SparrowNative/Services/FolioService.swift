import Foundation

private struct CreateFolioPayload: Encodable {
    let name: String
}

private struct SwitchFolioPayload: Encodable {
    let folioId: String
}

private struct InviteMemberPayload: Encodable {
    let name: String
    let email: String
    let password: String
}

private struct UpdateMemberRolePayload: Encodable {
    let userId: String
    let role: FolioRole
}

private struct RemoveMemberPayload: Encodable {
    let userId: String
}

struct FolioService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func fetchFolios(token: String) async throws -> FolioListResponse {
        let request = APIRequest(path: Endpoints.folios)
        return try await client.send(request, token: token, decode: FolioListResponse.self)
    }

    func switchFolio(token: String, folioId: String) async throws -> SwitchFolioResponse {
        let body = try JSONEncoder().encode(SwitchFolioPayload(folioId: folioId))
        let request = APIRequest(path: Endpoints.folios, method: "PATCH", body: body)
        return try await client.send(request, token: token, decode: SwitchFolioResponse.self)
    }

    func createFolio(token: String, name: String) async throws -> FolioOption {
        let body = try JSONEncoder().encode(CreateFolioPayload(name: name))
        let request = APIRequest(path: Endpoints.folios, method: "POST", body: body)
        let response = try await client.send(request, token: token, decode: CreateFolioResponse.self)
        return response.folio
    }

    func fetchMembers(token: String) async throws -> [FolioMember] {
        let request = APIRequest(path: Endpoints.folioMembers)
        let response = try await client.send(request, token: token, decode: FolioMembersResponse.self)
        return response.members
    }

    func inviteMember(token: String, name: String, email: String, password: String) async throws {
        let body = try JSONEncoder().encode(InviteMemberPayload(name: name, email: email, password: password))
        let request = APIRequest(path: Endpoints.folioMembers, method: "POST", body: body)
        _ = try await client.send(request, token: token, decode: InviteMemberResponse.self)
    }

    func updateMemberRole(token: String, userId: String, role: FolioRole) async throws {
        let body = try JSONEncoder().encode(UpdateMemberRolePayload(userId: userId, role: role))
        let request = APIRequest(path: Endpoints.folioMembers, method: "PATCH", body: body)
        _ = try await client.send(request, token: token, decode: InviteMemberResponse.self)
    }

    func removeMember(token: String, userId: String) async throws {
        let body = try JSONEncoder().encode(RemoveMemberPayload(userId: userId))
        let request = APIRequest(path: Endpoints.folioMembers, method: "DELETE", body: body)
        _ = try await client.send(request, token: token, decode: SettingsMutationResponse.self)
    }
}
