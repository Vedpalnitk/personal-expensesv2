import Foundation

enum Endpoints {
    static let authLogin = "/api/auth/login"
    static let authMe = "/api/auth/me"
    static let authLogout = "/api/auth/logout"

    static let expenses = "/api/expenses"
    static let income = "/api/income"
    static let investments = "/api/investments"
    static let transfers = "/api/transfers"
    static let remittances = "/api/remittances"
    static let ledger = "/api/ledger"

    static let budgets = "/api/budgets"
    static let goals = "/api/goals"
    static func goal(_ id: String) -> String { "\(goals)/\(id)" }

    static let metadata = "/api/metadata"
    static let metadataCategories = "/api/metadata/categories"
    static let accounts = "/api/accounts"
    static let folios = "/api/folios"
    static let folioMembers = "/api/folios/members"
    static let imports = "/api/imports"
}
