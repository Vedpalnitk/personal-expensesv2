import Foundation

enum DemoPreviewData {
    struct Payload {
        let entries: [LedgerEntry]
        let accounts: [AccountSummary]
        let vendorPayments: [VendorPaymentRecord]
    }

    private static let calendar = Calendar(identifier: .gregorian)
    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    static func payload(referenceDate: Date = Date()) -> Payload {
        var generatedEntries: [LedgerEntry] = []

        for monthOffset in 0..<6 {
            let monthsBack = 5 - monthOffset
            addMonthlyIncome(monthsBack: monthsBack, to: &generatedEntries, referenceDate: referenceDate)
            addMonthlyExpenses(monthsBack: monthsBack, to: &generatedEntries, referenceDate: referenceDate)
            addMonthlyInvestments(monthsBack: monthsBack, to: &generatedEntries, referenceDate: referenceDate)
        }

        addCurrentMonthSignals(to: &generatedEntries, referenceDate: referenceDate)

        let sortedEntries = generatedEntries.sorted { $0.dateLabel > $1.dateLabel }
        let accounts = [
            AccountSummary(
                id: "demo-account-checking",
                name: "Sparrow Checking",
                category: "cash",
                currency: "USD",
                balance: .init(available: 12_850)
            ),
            AccountSummary(
                id: "demo-account-savings",
                name: "Sparrow Savings",
                category: "cash",
                currency: "USD",
                balance: .init(available: 26_400)
            ),
            AccountSummary(
                id: "demo-account-investments",
                name: "Sparrow Investments",
                category: "investment",
                currency: "USD",
                balance: .init(available: 44_220)
            )
        ]

        let vendorPayments = [
            VendorPaymentRecord(
                id: "demo-vendor-cloud",
                amount: 420,
                status: "DUE",
                accountCurrency: "USD"
            ),
            VendorPaymentRecord(
                id: "demo-vendor-tools",
                amount: 180,
                status: "DUE",
                accountCurrency: "USD"
            ),
            VendorPaymentRecord(
                id: "demo-vendor-paid",
                amount: 230,
                status: "PAID",
                accountCurrency: "USD"
            )
        ]

        return Payload(entries: sortedEntries, accounts: accounts, vendorPayments: vendorPayments)
    }

    private static func addMonthlyIncome(monthsBack: Int, to entries: inout [LedgerEntry], referenceDate: Date) {
        let salaryAmount = 5_800 + (Double(5 - monthsBack) * 120)
        appendEntry(
            to: &entries,
            id: "demo-income-\(monthsBack)",
            monthsBack: monthsBack,
            day: 1,
            description: "Salary Credit",
            category: "Salary",
            amount: salaryAmount,
            kind: "INCOME",
            referenceDate: referenceDate
        )
    }

    private static func addMonthlyExpenses(monthsBack: Int, to entries: inout [LedgerEntry], referenceDate: Date) {
        appendEntry(
            to: &entries,
            id: "demo-rent-\(monthsBack)",
            monthsBack: monthsBack,
            day: 2,
            description: "Apartment Rent",
            category: "Housing",
            amount: 1_950,
            kind: "EXPENSE",
            referenceDate: referenceDate
        )
        appendEntry(
            to: &entries,
            id: "demo-grocery-\(monthsBack)",
            monthsBack: monthsBack,
            day: 8,
            description: "Groceries",
            category: "Groceries",
            amount: 440 + (Double(monthsBack) * 18),
            kind: "EXPENSE",
            referenceDate: referenceDate
        )
        appendEntry(
            to: &entries,
            id: "demo-dining-\(monthsBack)",
            monthsBack: monthsBack,
            day: 12,
            description: "Dining and Cafes",
            category: "Dining",
            amount: 210 + (Double(5 - monthsBack) * 12),
            kind: "EXPENSE",
            referenceDate: referenceDate
        )
        appendEntry(
            to: &entries,
            id: "demo-utilities-\(monthsBack)",
            monthsBack: monthsBack,
            day: 16,
            description: "Utilities",
            category: "Utilities",
            amount: 165 + Double(monthsBack * 6),
            kind: "EXPENSE",
            referenceDate: referenceDate
        )
        appendEntry(
            to: &entries,
            id: "demo-transport-\(monthsBack)",
            monthsBack: monthsBack,
            day: 21,
            description: "Transport",
            category: "Transport",
            amount: 130 + Double(monthsBack * 5),
            kind: "EXPENSE",
            referenceDate: referenceDate
        )
    }

    private static func addMonthlyInvestments(monthsBack: Int, to entries: inout [LedgerEntry], referenceDate: Date) {
        appendEntry(
            to: &entries,
            id: "demo-invest-\(monthsBack)",
            monthsBack: monthsBack,
            day: 5,
            description: "Index Fund SIP",
            category: "Index Funds",
            amount: 900 + (Double(5 - monthsBack) * 25),
            kind: "INVESTMENT",
            referenceDate: referenceDate
        )
    }

    private static func addCurrentMonthSignals(to entries: inout [LedgerEntry], referenceDate: Date) {
        appendEntry(
            to: &entries,
            id: "demo-current-travel",
            monthsBack: 0,
            day: 24,
            description: "Flight Booking",
            category: "Travel",
            amount: 980,
            kind: "EXPENSE",
            referenceDate: referenceDate
        )
        appendEntry(
            to: &entries,
            id: "demo-current-remit",
            monthsBack: 0,
            day: 10,
            description: "Family Remittance",
            category: "Remittances",
            amount: 320,
            kind: "EXPENSE",
            referenceDate: referenceDate
        )
        appendEntry(
            to: &entries,
            id: "demo-current-refund",
            monthsBack: 0,
            day: 19,
            description: "Insurance Reimbursement",
            category: "Reimbursement",
            amount: 240,
            kind: "INCOME",
            referenceDate: referenceDate
        )
    }

    private static func appendEntry(
        to entries: inout [LedgerEntry],
        id: String,
        monthsBack: Int,
        day: Int,
        description: String,
        category: String,
        amount: Double,
        kind: String,
        referenceDate: Date
    ) {
        guard let date = dateFor(monthsBack: monthsBack, day: day, referenceDate: referenceDate) else { return }
        entries.append(
            LedgerEntry(
                id: id,
                dateLabel: isoFormatter.string(from: date),
                description: description,
                category: category,
                amount: amount,
                currency: "USD",
                notes: "Preview data",
                paidBy: "Personal",
                kind: kind
            )
        )
    }

    private static func dateFor(monthsBack: Int, day: Int, referenceDate: Date) -> Date? {
        guard let monthDate = calendar.date(byAdding: .month, value: -monthsBack, to: referenceDate) else { return nil }
        let range = calendar.range(of: .day, in: .month, for: monthDate)
        let clampedDay = min(day, range?.count ?? day)

        var components = calendar.dateComponents([.year, .month], from: monthDate)
        components.day = clampedDay
        components.hour = 12
        components.minute = 0
        components.second = 0
        return calendar.date(from: components)
    }
}
