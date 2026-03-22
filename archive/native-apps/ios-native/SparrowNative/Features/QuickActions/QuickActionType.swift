import Foundation

enum QuickActionType: String, CaseIterable, Identifiable {
    case expense = "Add Expense"
    case income = "Add Income"
    case investment = "Add Investment"
    case transfer = "Add Transfer"
    case remittance = "Add Remittance"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .expense: return "minus.circle.fill"
        case .income: return "plus.circle.fill"
        case .investment: return "chart.line.uptrend.xyaxis.circle.fill"
        case .transfer: return "arrow.left.arrow.right.circle.fill"
        case .remittance: return "paperplane.circle.fill"
        }
    }
}
