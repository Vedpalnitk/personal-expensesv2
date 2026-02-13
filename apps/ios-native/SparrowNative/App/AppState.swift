import Foundation
import Observation

enum AppStateError: LocalizedError {
    case notAuthenticated
    case ledgerEntryNotFound
    case goalNotFound
    case invalidAmount
    case invalidField(String)
    case transferReadOnly

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Session expired. Sign in again to edit this transaction."
        case .ledgerEntryNotFound:
            return "Transaction no longer exists."
        case .goalNotFound:
            return "Goal no longer exists."
        case .invalidAmount:
            return "Enter a valid amount greater than zero."
        case .invalidField(let label):
            return "\(label) is required."
        case .transferReadOnly:
            return "Transfer rows are read-only."
        }
    }
}

@MainActor
enum SessionPhase {
    case checking
    case unauthenticated
    case authenticated
}

@MainActor
@Observable
final class AppState {
    @ObservationIgnored private let nightModeKey = "sparrow.native.nightModeEnabled"
    @ObservationIgnored private let previewDataKey = "sparrow.native.previewDataEnabled"

    var sessionPhase: SessionPhase = .checking
    var selectedTab: RootTab = .home
    var selectedMonth: Date = Date()
    var selectedAccountScope: String = "All Accounts"
    var isNightModeEnabled = false
    var isPreviewDataEnabled = true

    var quickActionPresented = false
    var activeQuickAction: QuickActionType?

    var currencyPreferences = CurrencyPreferences(baseCurrency: "USD", displayCurrency: "INR")

    var currentUser: SessionUser?
    var activeFolioName: String?
    var authError: String?
    var isAuthenticating = false
    var isInPreviewSession = false

    var dashboardSnapshot = DashboardSnapshot.empty
    var ledgerEntries: [LedgerEntry] = []
    var accounts: [AccountSummary] = []
    var goals: [GoalRecord] = []
    var budgets: [BudgetRecord] = []
    var incomeCategories: [MetadataCategory] = []
    var expenseCategories: [MetadataCategory] = []
    var dataError: String?
    var isRefreshingData = false

    @ObservationIgnored private let sessionStore = SessionStore()
    @ObservationIgnored private let authService: AuthService
    @ObservationIgnored private let ledgerService: LedgerService
    @ObservationIgnored private let accountService: AccountService
    @ObservationIgnored private let goalService: GoalService
    @ObservationIgnored private let budgetService: BudgetService
    @ObservationIgnored private var bootstrapped = false
    @ObservationIgnored private var authToken: String?

    init(config: APIConfig = .default) {
        let client = APIClient(config: config)
        self.authService = AuthService(client: client)
        self.ledgerService = LedgerService(client: client)
        self.accountService = AccountService(client: client)
        self.goalService = GoalService(client: client)
        self.budgetService = BudgetService(client: client)

        let defaults = UserDefaults.standard
        if defaults.object(forKey: previewDataKey) != nil {
            isPreviewDataEnabled = defaults.bool(forKey: previewDataKey)
        }
        if defaults.object(forKey: nightModeKey) != nil {
            isNightModeEnabled = defaults.bool(forKey: nightModeKey)
        }

        // Deterministic simulator/debug override:
        // launch with `-sparrow.native.nightModeEnabled YES|NO`.
        let args = ProcessInfo.processInfo.arguments
        if let flagIndex = args.firstIndex(of: "-sparrow.native.nightModeEnabled"), args.indices.contains(flagIndex + 1) {
            let raw = args[flagIndex + 1].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let enabled = ["1", "true", "yes", "on"].contains(raw)
            isNightModeEnabled = enabled
            defaults.set(enabled, forKey: nightModeKey)
        }
    }

    func bootstrapIfNeeded() async {
        guard !bootstrapped else { return }
        bootstrapped = true
        await bootstrapSession()
    }

    func bootstrapSession() async {
        sessionPhase = .checking
        authError = nil

        guard let token = sessionStore.loadToken() else {
            if isPreviewDataEnabled {
                enterPreviewMode()
                return
            }
            sessionPhase = .unauthenticated
            return
        }

        do {
            let me = try await authService.me(token: token)
            authToken = token
            currentUser = me.user
            activeFolioName = me.activeFolio?.name
            isInPreviewSession = false
            sessionPhase = .authenticated
            await refreshDashboardData()
        } catch {
            sessionStore.clearToken()
            authToken = nil
            currentUser = nil
            isInPreviewSession = false
            if isPreviewDataEnabled {
                enterPreviewMode()
            } else {
                sessionPhase = .unauthenticated
            }
        }
    }

    func login(email: String, password: String) async {
        authError = nil
        isAuthenticating = true
        defer { isAuthenticating = false }

        do {
            let session = try await authService.login(email: email, password: password)
            authToken = session.token
            sessionStore.saveToken(session.token)
            currentUser = session.user
            isInPreviewSession = false
            sessionPhase = .authenticated
            await refreshDashboardData()
        } catch {
            authError = "Login failed. Check credentials and API availability."
            sessionPhase = .unauthenticated
        }
    }

    func logout() async {
        if let token = authToken {
            try? await authService.logout(token: token)
        }
        sessionStore.clearToken()
        authToken = nil
        currentUser = nil
        activeFolioName = nil
        isInPreviewSession = false
        ledgerEntries = []
        accounts = []
        goals = []
        budgets = []
        incomeCategories = []
        expenseCategories = []
        dashboardSnapshot = .empty
        sessionPhase = .unauthenticated
    }

    func refreshDashboardData() async {
        guard let token = authToken else { return }
        isRefreshingData = true
        dataError = nil
        defer { isRefreshingData = false }

        do {
            async let ledger = ledgerService.fetchLedger(token: token)
            async let fetchedAccounts = accountService.fetchAccounts(token: token)
            let (entries, accountList) = try await (ledger, fetchedAccounts)
            let categories = (try? await ledgerService.fetchMetadataCategories(token: token))
                ?? Self.deriveCategories(from: entries)
            let fetchedGoals: [GoalRecord]
            do {
                fetchedGoals = try await goalService.fetchGoals(token: token)
            } catch {
                fetchedGoals = []
            }
            let currentMonth = Self.apiDateFormatter.string(from: Date()).prefix(7)
            let fetchedBudgets: [BudgetRecord]
            do {
                fetchedBudgets = try await budgetService.fetchBudgets(
                    token: token,
                    month: String(currentMonth),
                    currency: currencyPreferences.baseCurrency
                )
            } catch {
                fetchedBudgets = []
            }
            if entries.isEmpty && isPreviewDataEnabled {
                applyPreviewData()
            } else {
                ledgerEntries = entries
                self.accounts = accountList
                goals = fetchedGoals
                budgets = fetchedBudgets
                incomeCategories = categories.income
                expenseCategories = categories.expense
                dashboardSnapshot = DashboardSnapshot.make(
                    entries: entries,
                    accounts: accountList,
                    displayCurrency: currencyPreferences.baseCurrency
                )
            }
        } catch {
            if isPreviewDataEnabled && ledgerEntries.isEmpty {
                applyPreviewData()
            } else {
                dataError = "Unable to refresh data from server."
            }
        }
    }

    func openQuickActions() {
        quickActionPresented = true
    }

    func selectQuickAction(_ action: QuickActionType) {
        activeQuickAction = action
        quickActionPresented = false
    }

    func setNightModeEnabled(_ enabled: Bool) {
        isNightModeEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: nightModeKey)
    }

    func setPreviewDataEnabled(_ enabled: Bool) {
        isPreviewDataEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: previewDataKey)

        if enabled && ledgerEntries.isEmpty {
            applyPreviewData()
        }
    }

    func loadPreviewDataNow() {
        applyPreviewData()
    }

    func updateLedgerEntry(
        id: String,
        entryType: String,
        date: Date,
        description: String,
        category: String,
        amount: Double,
        notes: String?
    ) async throws {
        let cleanDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNotes = notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        let nextEntryType = entryType.uppercased()

        guard !cleanDescription.isEmpty else { throw AppStateError.invalidField("Description") }
        guard !cleanCategory.isEmpty else { throw AppStateError.invalidField("Category") }
        guard amount > 0, amount.isFinite else { throw AppStateError.invalidAmount }
        guard ["EXPENSE", "INCOME", "INVESTMENT"].contains(nextEntryType) else {
            throw AppStateError.invalidField("Type")
        }

        let encodedDate = Self.isoFormatter.string(from: date)
        guard let existingEntry = ledgerEntries.first(where: { $0.id == id }) else {
            throw AppStateError.ledgerEntryNotFound
        }
        if (existingEntry.kind ?? "").uppercased() == "TRANSFER" {
            throw AppStateError.transferReadOnly
        }

        if isInPreviewSession {
            try applyLocalLedgerUpdate(
                id: id,
                entryType: nextEntryType,
                dateLabel: encodedDate,
                description: cleanDescription,
                category: cleanCategory,
                amount: amount,
                notes: cleanNotes?.isEmpty == true ? nil : cleanNotes
            )
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }

        let payload = LedgerUpdatePayload(
            id: id,
            entryType: nextEntryType,
            date: encodedDate,
            description: cleanDescription,
            category: cleanCategory,
            amount: amount,
            notes: cleanNotes?.isEmpty == true ? nil : cleanNotes
        )
        let updated = try await ledgerService.updateLedgerEntry(token: token, payload: payload)

        guard let index = ledgerEntries.firstIndex(where: { $0.id == id }) else {
            throw AppStateError.ledgerEntryNotFound
        }
        ledgerEntries[index] = updated
        refreshDerivedDashboardState()
        Task { @MainActor in
            await refreshDashboardData()
        }
    }

    func createExpense(
        date: Date,
        description: String,
        category: String,
        amount: Double,
        notes: String?,
        accountId: String?,
        recurrence: RecurrenceValue
    ) async throws {
        let cleanDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNotes = notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanDescription.isEmpty else { throw AppStateError.invalidField("Description") }
        guard !cleanCategory.isEmpty else { throw AppStateError.invalidField("Category") }
        guard amount > 0, amount.isFinite else { throw AppStateError.invalidAmount }

        let payload = CreateExpensePayload(
            date: Self.apiDateFormatter.string(from: date),
            description: cleanDescription,
            category: cleanCategory,
            amount: amount,
            notes: cleanNotes?.isEmpty == true ? nil : cleanNotes,
            accountId: accountId,
            recurrence: recurrence
        )

        if isInPreviewSession {
            applyLocalCreatedEntry(
                kind: "EXPENSE",
                date: date,
                description: cleanDescription,
                category: cleanCategory,
                amount: amount,
                notes: cleanNotes,
                paidBy: accountName(for: accountId)
            )
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        try await ledgerService.createExpense(token: token, payload: payload)
        await refreshDashboardData()
    }

    func createIncome(
        date: Date,
        description: String,
        categoryId: String,
        categoryName: String,
        amount: Double,
        notes: String?,
        accountId: String?,
        currency: String,
        recurrence: RecurrenceValue
    ) async throws {
        let cleanDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCategoryId = categoryId.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCategoryName = categoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCurrency = currency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanNotes = notes?.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanDescription.isEmpty else { throw AppStateError.invalidField("Description") }
        guard !cleanCategoryId.isEmpty else { throw AppStateError.invalidField("Category") }
        guard amount > 0, amount.isFinite else { throw AppStateError.invalidAmount }
        guard !cleanCurrency.isEmpty else { throw AppStateError.invalidField("Currency") }

        let payload = CreateIncomePayload(
            amount: amount,
            currency: cleanCurrency,
            categoryId: cleanCategoryId,
            accountId: accountId,
            receivedDate: Self.apiDateFormatter.string(from: date),
            description: cleanDescription,
            notes: cleanNotes?.isEmpty == true ? nil : cleanNotes,
            recurrence: recurrence
        )

        if isInPreviewSession {
            applyLocalCreatedEntry(
                kind: "INCOME",
                date: date,
                description: cleanDescription,
                category: cleanCategoryName,
                amount: amount,
                notes: cleanNotes,
                paidBy: accountName(for: accountId),
                currency: cleanCurrency
            )
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        try await ledgerService.createIncome(token: token, payload: payload)
        await refreshDashboardData()
    }

    func createInvestment(
        date: Date,
        description: String,
        amount: Double,
        notes: String?,
        accountId: String?,
        currency: String,
        recurrence: RecurrenceValue
    ) async throws {
        let cleanDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCurrency = currency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanNotes = notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanDescription.isEmpty else { throw AppStateError.invalidField("Description") }
        guard amount > 0, amount.isFinite else { throw AppStateError.invalidAmount }
        guard !cleanCurrency.isEmpty else { throw AppStateError.invalidField("Currency") }

        let payload = CreateInvestmentPayload(
            date: Self.apiDateFormatter.string(from: date),
            accountId: accountId,
            amount: amount,
            description: cleanDescription,
            note: cleanNotes?.isEmpty == true ? nil : cleanNotes,
            currency: cleanCurrency,
            recurrence: recurrence
        )

        if isInPreviewSession {
            applyLocalCreatedEntry(
                kind: "INVESTMENT",
                date: date,
                description: cleanDescription,
                category: "Investment",
                amount: amount,
                notes: cleanNotes,
                paidBy: accountName(for: accountId),
                currency: cleanCurrency
            )
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        try await ledgerService.createInvestment(token: token, payload: payload)
        await refreshDashboardData()
    }

    func createTransfer(
        date: Date,
        fromAccountId: String,
        toAccountId: String,
        amount: Double,
        reference: String?,
        description: String?,
        recurrence: RecurrenceValue
    ) async throws {
        let cleanFrom = fromAccountId.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTo = toAccountId.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanReference = reference?.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDescription = description?.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanFrom.isEmpty else { throw AppStateError.invalidField("From account") }
        guard !cleanTo.isEmpty else { throw AppStateError.invalidField("To account") }
        guard cleanFrom != cleanTo else { throw AppStateError.invalidField("To account") }
        guard amount > 0, amount.isFinite else { throw AppStateError.invalidAmount }

        let payload = CreateTransferPayload(
            fromAccountId: cleanFrom,
            toAccountId: cleanTo,
            amount: amount,
            date: Self.apiDateFormatter.string(from: date),
            reference: cleanReference?.isEmpty == true ? nil : cleanReference,
            description: cleanDescription?.isEmpty == true ? nil : cleanDescription,
            recurrence: recurrence
        )

        if isInPreviewSession {
            let fromName = accountName(for: cleanFrom)
            let toName = accountName(for: cleanTo)
            let text = (cleanDescription?.isEmpty == false ? cleanDescription! : "Transfer to \(toName)")
            applyLocalCreatedEntry(
                kind: "TRANSFER",
                date: date,
                description: text,
                category: "Transfers",
                amount: -abs(amount),
                notes: cleanReference,
                paidBy: fromName
            )
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        try await ledgerService.createTransfer(token: token, payload: payload)
        await refreshDashboardData()
    }

    func createRemittance(
        date: Date,
        fromAccountId: String,
        toAccountId: String,
        debitAmount: Double,
        creditAmount: Double,
        reference: String?,
        recurrence: RecurrenceValue
    ) async throws {
        let cleanFrom = fromAccountId.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTo = toAccountId.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanReference = reference?.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanFrom.isEmpty else { throw AppStateError.invalidField("From account") }
        guard !cleanTo.isEmpty else { throw AppStateError.invalidField("To account") }
        guard cleanFrom != cleanTo else { throw AppStateError.invalidField("To account") }
        guard debitAmount > 0, debitAmount.isFinite else { throw AppStateError.invalidAmount }
        guard creditAmount > 0, creditAmount.isFinite else { throw AppStateError.invalidAmount }

        let payload = CreateRemittancePayload(
            fromAccountId: cleanFrom,
            toAccountId: cleanTo,
            debitAmount: debitAmount,
            creditAmount: creditAmount,
            date: Self.apiDateFormatter.string(from: date),
            reference: cleanReference?.isEmpty == true ? nil : cleanReference,
            recurrence: recurrence
        )

        if isInPreviewSession {
            let toName = accountName(for: cleanTo)
            applyLocalCreatedEntry(
                kind: "TRANSFER",
                date: date,
                description: "Remittance to \(toName)",
                category: "Remittance",
                amount: -abs(debitAmount),
                notes: cleanReference,
                paidBy: accountName(for: cleanFrom)
            )
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        try await ledgerService.createRemittance(token: token, payload: payload)
        await refreshDashboardData()
    }

    func createBudget(
        group: String,
        month: Date,
        amount: Double,
        currency: String
    ) async throws {
        let cleanGroup = group.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCurrency = currency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        guard !cleanGroup.isEmpty else { throw AppStateError.invalidField("Group") }
        guard !cleanCurrency.isEmpty else { throw AppStateError.invalidField("Currency") }
        guard amount >= 0, amount.isFinite else { throw AppStateError.invalidField("Amount") }

        let monthToken = Self.monthTokenFormatter.string(from: month)

        if isInPreviewSession {
            budgets.removeAll {
                $0.group == cleanGroup
                    && $0.currency == cleanCurrency
                    && $0.month.prefix(7) == monthToken
            }
            let previewBudget = BudgetRecord(
                id: "preview-budget-\(UUID().uuidString.lowercased())",
                group: cleanGroup,
                month: "\(monthToken)-01T00:00:00.000Z",
                amount: amount,
                currency: cleanCurrency
            )
            budgets.append(previewBudget)
            budgets.sort {
                if $0.group == $1.group { return $0.currency < $1.currency }
                return $0.group.localizedCaseInsensitiveCompare($1.group) == .orderedAscending
            }
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        let payload = BudgetCreatePayload(
            group: cleanGroup,
            month: monthToken,
            amount: amount,
            currency: cleanCurrency
        )
        let saved = try await budgetService.createBudget(token: token, payload: payload)
        budgets.removeAll { $0.id == saved.id }
        budgets.append(saved)
        await refreshDashboardData()
    }

    func createGoal(
        name: String,
        type: String,
        status: String,
        currency: String,
        targetAmount: Double,
        currentAmount: Double,
        targetDate: Date?,
        priority: Int,
        notes: String?
    ) async throws {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanType = type.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanStatus = status.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanCurrency = currency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanNotes = notes?.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanName.isEmpty else { throw AppStateError.invalidField("Goal name") }
        guard !cleanType.isEmpty else { throw AppStateError.invalidField("Type") }
        guard !cleanStatus.isEmpty else { throw AppStateError.invalidField("Status") }
        guard !cleanCurrency.isEmpty else { throw AppStateError.invalidField("Currency") }
        guard targetAmount > 0, targetAmount.isFinite else { throw AppStateError.invalidAmount }
        guard currentAmount >= 0, currentAmount.isFinite else { throw AppStateError.invalidField("Current amount") }

        let targetDateToken = targetDate.map { Self.apiDateFormatter.string(from: $0) }

        if isInPreviewSession {
            let previewGoal = GoalRecord(
                id: "preview-goal-\(UUID().uuidString.lowercased())",
                name: cleanName,
                currency: cleanCurrency,
                description: nil,
                type: cleanType,
                status: cleanStatus,
                targetAmount: targetAmount,
                currentAmount: currentAmount,
                targetDate: targetDateToken,
                startDate: Self.apiDateFormatter.string(from: Date()),
                completedDate: nil,
                priority: priority,
                progress: targetAmount > 0 ? (currentAmount / targetAmount) * 100 : 0,
                notes: cleanNotes?.isEmpty == true ? nil : cleanNotes
            )
            goals.insert(previewGoal, at: 0)
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        let payload = GoalCreatePayload(
            name: cleanName,
            description: nil,
            type: cleanType,
            status: cleanStatus,
            currency: cleanCurrency,
            targetAmount: targetAmount,
            currentAmount: currentAmount,
            targetDate: targetDateToken,
            priority: priority,
            notes: cleanNotes?.isEmpty == true ? nil : cleanNotes,
            attachments: []
        )
        let saved = try await goalService.createGoal(token: token, payload: payload)
        goals.insert(saved, at: 0)
        await refreshDashboardData()
    }

    func updateGoalProgress(
        id: String,
        currentAmount: Double,
        notes: String?
    ) async throws {
        guard currentAmount >= 0, currentAmount.isFinite else { throw AppStateError.invalidAmount }
        guard let index = goals.firstIndex(where: { $0.id == id }) else { throw AppStateError.goalNotFound }

        let existing = goals[index]
        let cleanedNotes = notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        let nextStatus: String = {
            if currentAmount >= existing.targetAmount { return "ACHIEVED" }
            if currentAmount > 0 { return "IN_PROGRESS" }
            return "NOT_STARTED"
        }()

        if isInPreviewSession {
            goals[index] = GoalRecord(
                id: existing.id,
                name: existing.name,
                currency: existing.currency,
                description: existing.description,
                type: existing.type,
                status: nextStatus,
                targetAmount: existing.targetAmount,
                currentAmount: currentAmount,
                targetDate: existing.targetDate,
                startDate: existing.startDate,
                completedDate: nextStatus == "ACHIEVED" ? (existing.completedDate ?? Self.apiDateFormatter.string(from: Date())) : existing.completedDate,
                priority: existing.priority,
                progress: existing.targetAmount > 0 ? (currentAmount / existing.targetAmount) * 100 : 0,
                notes: cleanedNotes?.isEmpty == true ? nil : cleanedNotes
            )
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        let payload = GoalUpdatePayload(
            name: nil,
            description: nil,
            type: nil,
            status: nextStatus,
            currency: nil,
            targetAmount: existing.targetAmount,
            currentAmount: currentAmount,
            targetDate: nil,
            priority: nil,
            completedDate: nil,
            notes: cleanedNotes?.isEmpty == true ? nil : cleanedNotes,
            attachments: nil
        )
        let saved = try await goalService.updateGoal(token: token, id: id, payload: payload)
        goals[index] = saved
        await refreshDashboardData()
    }

    func enterPreviewMode() {
        authToken = nil
        sessionStore.clearToken()
        currentUser = SessionUser(
            id: "preview-user",
            email: "preview@sparrow.app",
            name: "Preview Workspace",
            role: "OWNER",
            isAdmin: true
        )
        activeFolioName = "Sparrow Preview"
        isInPreviewSession = true
        sessionPhase = .authenticated
        applyPreviewData()
    }

    private func applyPreviewData() {
        let payload = DemoPreviewData.payload(referenceDate: Date())
        ledgerEntries = payload.entries
        accounts = payload.accounts
        goals = payload.goals
        budgets = payload.budgets
        let derived = Self.deriveCategories(from: payload.entries)
        incomeCategories = derived.income
        expenseCategories = derived.expense
        refreshDerivedDashboardState()
        dataError = nil

        if activeFolioName == nil || activeFolioName?.isEmpty == true {
            activeFolioName = "Sparrow Preview"
        }
    }

    private func applyLocalLedgerUpdate(
        id: String,
        entryType: String,
        dateLabel: String,
        description: String,
        category: String,
        amount: Double,
        notes: String?
    ) throws {
        guard let index = ledgerEntries.firstIndex(where: { $0.id == id }) else {
            throw AppStateError.ledgerEntryNotFound
        }
        let current = ledgerEntries[index]
        let nextCategory = entryType == "INVESTMENT" ? "Investment" : category
        ledgerEntries[index] = LedgerEntry(
            id: current.id,
            dateLabel: dateLabel,
            description: description,
            category: nextCategory,
            amount: amount,
            currency: current.currency,
            notes: notes,
            paidBy: current.paidBy,
            kind: entryType
        )
        refreshDerivedDashboardState()
    }

    private func refreshDerivedDashboardState() {
        dashboardSnapshot = DashboardSnapshot.make(
            entries: ledgerEntries,
            accounts: accounts,
            displayCurrency: currencyPreferences.baseCurrency
        )
    }

    private func applyLocalCreatedEntry(
        kind: String,
        date: Date,
        description: String,
        category: String,
        amount: Double,
        notes: String?,
        paidBy: String,
        currency: String? = nil
    ) {
        let trimmedNotes = notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = LedgerEntry(
            id: "preview-\(UUID().uuidString.lowercased())",
            dateLabel: Self.isoFormatter.string(from: date),
            description: description,
            category: category,
            amount: amount,
            currency: currency ?? currencyForAccount(named: paidBy) ?? currencyPreferences.baseCurrency,
            notes: trimmedNotes?.isEmpty == true ? nil : trimmedNotes,
            paidBy: paidBy,
            kind: kind
        )
        ledgerEntries.insert(entry, at: 0)
        refreshDerivedDashboardState()
    }

    private func accountName(for accountId: String?) -> String {
        guard let accountId else { return "Unassigned" }
        return accounts.first(where: { $0.id == accountId })?.name ?? "Unassigned"
    }

    private func currencyForAccount(named accountName: String) -> String? {
        accounts.first(where: { $0.name == accountName })?.currency
    }

    private static func deriveCategories(from entries: [LedgerEntry]) -> MetadataCategorySet {
        let income = Set(entries.filter { ($0.kind ?? "").uppercased() == "INCOME" }.map { $0.category })
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            .map { MetadataCategory(id: "derived-income-\($0.lowercased().replacingOccurrences(of: " ", with: "-"))", name: $0, kind: "INCOME", isSystem: false, slug: nil, isActive: true) }
        let expense = Set(entries.filter { ["EXPENSE", "INVESTMENT"].contains(($0.kind ?? "").uppercased()) }.map { $0.category })
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            .map { MetadataCategory(id: "derived-expense-\($0.lowercased().replacingOccurrences(of: " ", with: "-"))", name: $0, kind: "EXPENSE", isSystem: false, slug: nil, isActive: true) }
        return MetadataCategorySet(income: income, expense: expense)
    }

    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let apiDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let monthTokenFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM"
        return formatter
    }()
}
