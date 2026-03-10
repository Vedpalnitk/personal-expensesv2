import Foundation

enum FolioRole: String, Codable, CaseIterable, Identifiable {
    case owner = "OWNER"
    case member = "MEMBER"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .owner: return "Owner"
        case .member: return "Member"
        }
    }
}

struct SessionUser: Codable {
    let id: String
    let email: String
    let name: String?
    let role: String?
    let isAdmin: Bool?
}

struct ActiveFolio: Decodable {
    let folioId: String?
    let folioName: String?
    let role: FolioRole?

    var name: String? { folioName }

    enum CodingKeys: String, CodingKey {
        case folioId
        case folioName
        case legacyName = "name"
        case role
    }

    init(folioId: String?, folioName: String?, role: FolioRole?) {
        self.folioId = folioId
        self.folioName = folioName
        self.role = role
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        folioId = try container.decodeIfPresent(String.self, forKey: .folioId)
        folioName =
            try container.decodeIfPresent(String.self, forKey: .folioName)
            ?? container.decodeIfPresent(String.self, forKey: .legacyName)
        role = try container.decodeIfPresent(FolioRole.self, forKey: .role)
    }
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
