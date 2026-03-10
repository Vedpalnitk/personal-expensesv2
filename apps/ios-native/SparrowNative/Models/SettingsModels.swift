import Foundation

enum AccountCategory: String, Codable, CaseIterable, Identifiable {
    case savings = "SAVINGS"
    case deposit = "DEPOSIT"
    case investment = "INVESTMENT"
    case creditCard = "CREDIT_CARD"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .savings: return "Savings / Checking"
        case .deposit: return "Deposits"
        case .investment: return "Investments"
        case .creditCard: return "Credit Cards"
        }
    }

    var subtitle: String {
        switch self {
        case .savings: return "Daily-use and emergency accounts"
        case .deposit: return "Recurring deposits and term deposits"
        case .investment: return "Brokerage, mutual fund, retirement accounts"
        case .creditCard: return "Cards to track repayments and statements"
        }
    }
}

enum CategoryKind: String, Codable, CaseIterable, Identifiable {
    case income = "INCOME"
    case expense = "EXPENSE"

    var id: String { rawValue }
}

struct SettingsCurrencySelection: Decodable {
    let primary: String
    let secondary: String?
}

struct SettingsCurrencyOptions: Decodable {
    let available: [String]
    let selected: SettingsCurrencySelection
}

struct SettingsSetupState: Decodable {
    let checklistDismissed: Bool
    let currencyConfirmed: Bool

    init(checklistDismissed: Bool, currencyConfirmed: Bool) {
        self.checklistDismissed = checklistDismissed
        self.currencyConfirmed = currencyConfirmed
    }
}

struct SettingsMetadataResponse: Decodable {
    let currencies: SettingsCurrencyOptions
    let setup: SettingsSetupState?
    let categories: MetadataCategoryBucket
    let accounts: [AccountSummary]
}

struct SettingsMutationResponse: Decodable {
    let success: Bool?
}

struct FolioListResponse: Decodable {
    let activeFolioId: String?
    let folios: [FolioOption]
}

struct FolioOption: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let role: FolioRole
    let isActive: Bool
}

struct CreateFolioResponse: Decodable {
    let folio: FolioOption
}

struct SwitchFolioResponse: Decodable {
    let activeFolioId: String?
    let activeFolio: ActiveFolio?
}

struct FolioMembersResponse: Decodable {
    let members: [FolioMember]
}

struct FolioMember: Decodable, Identifiable, Hashable {
    let id: String
    let userId: String
    let role: FolioRole
    let email: String
    let name: String?
    let isActive: Bool
    let createdAt: String

    var displayName: String {
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? email : trimmed
    }
}

struct InviteMemberResponse: Decodable {
    let member: FolioMemberSummary
}

struct FolioMemberSummary: Decodable {
    let id: String
    let userId: String
    let role: FolioRole
}

struct CreateAccountPayload: Encodable {
    let name: String
    let category: AccountCategory
    let currency: String
}

struct UpdateAccountPayload: Encodable {
    let id: String
    let name: String
    let currency: String
}

struct DeleteAccountPayload: Encodable {
    let id: String
}

struct CreateAccountResponse: Decodable {
    let account: AccountSummary
}

struct UpdateAccountResponse: Decodable {
    let account: AccountSummary
}

struct CategorySelectionPayload: Encodable {
    let selectedCategoryIds: [String]
}

struct CurrencySettingsPayload: Encodable {
    let primaryCurrency: String
    let secondaryCurrency: String?
    let setupCurrencyConfirmed: Bool
}

struct CreateCategoryPayload: Encodable {
    let name: String
    let kind: CategoryKind
    let group: String?
}

struct RenameCategoryPayload: Encodable {
    let id: String
    let name: String
}

struct CategoryMutationResponse: Decodable {
    let category: MetadataCategory
}

enum IngestionSourceType: String, Codable, CaseIterable, Identifiable {
    case csv
    case text
    case pdf
    case ofx

    var id: String { rawValue }

    var title: String {
        switch self {
        case .csv: return "CSV"
        case .text: return "Text"
        case .pdf: return "PDF"
        case .ofx: return "OFX"
        }
    }
}

enum IngestionPreviewCategory: String, Codable, CaseIterable, Identifiable {
    case income = "INCOME"
    case expense = "EXPENSE"
    case investment = "INVESTMENT"

    var id: String { rawValue }
}

struct IngestionPreviewRow: Codable, Identifiable, Hashable {
    let date: String
    let description: String
    let amount: Double
    let category: IngestionPreviewCategory
    let categoryName: String
    let confidence: Double

    var id: String {
        "\(date)|\(description)|\(amount)|\(category.rawValue)|\(categoryName)"
    }
}

struct IngestionRequestPayload: Encodable {
    let sourceType: IngestionSourceType
    let content: String
    let accountId: String
    let currency: String?
    let dryRun: Bool
    let transactions: [IngestionPreviewSaveRow]?
}

struct IngestionPreviewSaveRow: Encodable, Hashable {
    let date: String
    let description: String
    let amount: Double
    let category: IngestionPreviewCategory
    let categoryName: String
    let currency: String?
}

struct IngestionResponse: Decodable {
    let warnings: [String]?
    let transactions: [IngestionPreviewRow]?
    let createdCount: Int?
}
