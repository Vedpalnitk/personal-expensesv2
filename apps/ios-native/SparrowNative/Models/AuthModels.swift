import Foundation

struct SessionUser: Codable {
    let id: String
    let email: String
    let name: String?
    let role: String?
    let isAdmin: Bool?
}

struct ActiveFolio: Codable {
    let folioId: String?
    let name: String?
}

struct LoginResponse: Decodable {
    let user: SessionUser
    let token: String
}

struct MeResponse: Decodable {
    let user: SessionUser
    let activeFolio: ActiveFolio?
    let needsSetup: Bool?
}

struct LoginPayload: Encodable {
    let email: String
    let password: String
}
