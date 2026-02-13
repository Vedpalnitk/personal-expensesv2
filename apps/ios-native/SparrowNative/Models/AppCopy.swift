import Foundation

enum AppCopy {
    enum Brand {
        static let appName = "Sparrow Expenses"
        static let heroTitle = "Your money story, organized and intentional."
        static let heroSubtitle = "Upload statements and Sparrow will understand, categorize, and populate your ledger. No account linking required, so your data stays in your control."
    }

    enum Dashboard {
        static let overallNetWorthTitle = "Overall net worth"
        static let overallNetWorthSubtitle = "Multi-currency snapshot"
        static let smartInsightsTitle = "Smart Insights"
        static let smartInsightsSubtitle = "Highlights from your spending history"
        static let moneyflowSummaryTitle = "Moneyflow summary"
        static let moneyflowSummarySubtitle = "Inflow, outflow, and net month-to-date"
        static let goalsProgressTitle = "Goals progress"
        static let goalsProgressSubtitle = "Latest milestones across goals"
        static let recentTransactionsTitle = "Recent transactions"
        static let recentTransactionsSubtitle = "Latest ledger entries"
    }

    enum Insights {
        static let incomeVsExpense = "Income vs expenses"
        static let expenseTimeline = "Expense timeline"
        static let cashflowBridge = "Cashflow bridge"
        static let investmentMix = "Investment mix"
        static let spendingSankey = "Spending flow"
        static let spendingCalendar = "Spending calendar"
        static let categoryTreemap = "Category treemap"
        static let weeklySpendRhythm = "Weekly spend rhythm"
        static let cashRunway = "Cash runway"
        static let categorySpike = "Category spike"
    }

    enum Plan {
        static let budgetVsSpendTitle = "Budget vs spend"
        static let budgetVsSpendSubtitle = "Budget vs spend by group"
        static let goalsProgressTitle = "Goals progress"
        static let goalsProgressSubtitle = "Funding progress by goal"
    }

    enum Settings {
        static let profileTitle = "Profile"
        static let profileSubtitle = "Account and active workspace"
        static let currencyTitle = "Currencies"
        static let currencySubtitle = "Primary and secondary reporting currency"
        static let metadataTitle = "Metadata"
        static let metadataSubtitle = "Accounts and category taxonomy"
    }
}
