import Foundation

struct LedgerResponse: Decodable {
    let entries: [LedgerEntry]
}

struct LedgerEntry: Decodable, Identifiable {
    let id: String
    let dateLabel: String
    let description: String
    let category: String
    let amount: Double
    let currency: String?
    let notes: String?
    let paidBy: String?
    let kind: String?

    var signedAmount: Double {
        switch (kind ?? "").uppercased() {
        case "EXPENSE":
            return -abs(amount)
        case "INCOME":
            return abs(amount)
        case "INVESTMENT":
            return -abs(amount)
        default:
            return amount
        }
    }
}

struct AccountsResponse: Decodable {
    let accounts: [AccountSummary]
}

struct VendorPaymentsResponse: Decodable {
    let vendorPayments: [VendorPaymentRecord]
}

struct VendorPaymentRecord: Decodable, Identifiable {
    let id: String
    let amount: Double
    let status: String
    let accountCurrency: String?
}

struct AccountSummary: Decodable, Identifiable {
    struct AccountBalance: Decodable {
        let available: Double
    }

    let id: String
    let name: String
    let category: String
    let currency: String
    let balance: AccountBalance
}

struct DashboardSnapshot {
    let netWorth: Double
    let cashPosition: Double
    let liabilitiesDue: Double
    let monthIncome: Double
    let monthExpense: Double
    let netDelta: Double

    static let empty = DashboardSnapshot(
        netWorth: 0,
        cashPosition: 0,
        liabilitiesDue: 0,
        monthIncome: 0,
        monthExpense: 0,
        netDelta: 0
    )

    static func make(
        entries: [LedgerEntry],
        accounts: [AccountSummary],
        vendorPayments: [VendorPaymentRecord] = [],
        displayCurrency: String
    ) -> DashboardSnapshot {
        let now = Date()
        let calendar = Calendar.current
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now

        let monthEntries = entries.filter { entry in
            let currency = entry.currency ?? displayCurrency
            guard
                currency == displayCurrency,
                let date = parseDate(entry.dateLabel)
            else {
                return false
            }
            return date >= startOfMonth
        }

        let monthIncome = monthEntries.reduce(0.0) { partial, entry in
            partial + max(entry.signedAmount, 0)
        }
        let monthExpense = monthEntries.reduce(0.0) { partial, entry in
            partial + abs(min(entry.signedAmount, 0))
        }
        let cashPosition = accounts.reduce(0.0) { partial, account in
            guard account.currency == displayCurrency else { return partial }
            return partial + account.balance.available
        }

        let liabilitiesDue = vendorPayments.reduce(0.0) { partial, payment in
            guard payment.status.uppercased() == "DUE" else { return partial }
            let currency = payment.accountCurrency ?? displayCurrency
            guard currency == displayCurrency else { return partial }
            return partial + payment.amount
        }

        return DashboardSnapshot(
            netWorth: cashPosition - liabilitiesDue,
            cashPosition: cashPosition,
            liabilitiesDue: liabilitiesDue,
            monthIncome: monthIncome,
            monthExpense: monthExpense,
            netDelta: monthIncome - monthExpense
        )
    }
}

private func parseDate(_ value: String) -> Date? {
    let formatter = ISO8601DateFormatter()
    if let date = formatter.date(from: value) {
        return date
    }
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter.date(from: value)
}
