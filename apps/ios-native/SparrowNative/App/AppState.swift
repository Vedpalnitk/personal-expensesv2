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
    @ObservationIgnored private static let supportedSettingsCurrencies = ["INR", "USD", "EUR", "GBP", "SGD"]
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

    var currencyPreferences = CurrencyPreferences(baseCurrency: "USD", displayCurrency: nil)

    var currentUser: SessionUser?
    var activeFolio: ActiveFolio?
    var activeFolioName: String?
    var currentFolioRole: FolioRole?
    var availableFolios: [FolioOption] = []
    var folioMembers: [FolioMember] = []
    var availableCurrencies: [String] = ["USD"]
    var selectedCategoryIds: Set<String> = []
    var settingsSetup = SettingsSetupState(checklistDismissed: false, currencyConfirmed: false)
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
    @ObservationIgnored private let settingsService: SettingsService
    @ObservationIgnored private let accountService: AccountService
    @ObservationIgnored private let folioService: FolioService
    @ObservationIgnored private let goalService: GoalService
    @ObservationIgnored private let budgetService: BudgetService
    @ObservationIgnored private let ingestionService: IngestionService
    @ObservationIgnored private var bootstrapped = false
    @ObservationIgnored private var authToken: String?

    init(config: APIConfig = .default) {
        let client = APIClient(config: config)
        self.authService = AuthService(client: client)
        self.ledgerService = LedgerService(client: client)
        self.settingsService = SettingsService(client: client)
        self.accountService = AccountService(client: client)
        self.folioService = FolioService(client: client)
        self.goalService = GoalService(client: client)
        self.budgetService = BudgetService(client: client)
        self.ingestionService = IngestionService(client: client)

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
            activeFolio = me.activeFolio
            activeFolioName = me.activeFolio?.folioName
            currentFolioRole = me.activeFolio?.role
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
            let me = try await authService.me(token: session.token)
            activeFolio = me.activeFolio
            activeFolioName = me.activeFolio?.folioName
            currentFolioRole = me.activeFolio?.role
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
        activeFolio = nil
        activeFolioName = nil
        currentFolioRole = nil
        availableFolios = []
        folioMembers = []
        availableCurrencies = ["USD"]
        selectedCategoryIds = []
        settingsSetup = SettingsSetupState(checklistDismissed: false, currencyConfirmed: false)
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
            async let settingsResponse = settingsService.fetchSettings(token: token)
            async let ledger = ledgerService.fetchLedger(token: token)
            async let fetchedAccounts = accountService.fetchAccounts(token: token)
            let (settings, entries, accountList) = try await (settingsResponse, ledger, fetchedAccounts)
            applySettings(settings)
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
                incomeCategories = settings.categories.income
                expenseCategories = settings.categories.expense
                dashboardSnapshot = DashboardSnapshot.make(
                    entries: entries,
                    accounts: accountList,
                    displayCurrency: currencyPreferences.baseCurrency
                )
            }
            await refreshFolioStateIfNeeded()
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

    var isOwner: Bool {
        currentFolioRole == .owner
    }

    func switchActiveFolio(to folioId: String) async throws {
        guard !folioId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AppStateError.invalidField("Folio")
        }

        if isInPreviewSession {
            activeFolio = ActiveFolio(folioId: folioId, folioName: "Sparrow Preview", role: .owner)
            activeFolioName = activeFolio?.folioName
            currentFolioRole = .owner
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        let response = try await folioService.switchFolio(token: token, folioId: folioId)
        activeFolio = response.activeFolio
        activeFolioName = response.activeFolio?.folioName
        currentFolioRole = response.activeFolio?.role
        await refreshDashboardData()
    }

    func createFolio(named name: String) async throws {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { throw AppStateError.invalidField("Folio name") }

        if isInPreviewSession {
            let option = FolioOption(id: "preview-folio-\(UUID().uuidString.lowercased())", name: cleanName, role: .owner, isActive: true)
            availableFolios = [option]
            activeFolio = ActiveFolio(folioId: option.id, folioName: option.name, role: option.role)
            activeFolioName = option.name
            currentFolioRole = .owner
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        _ = try await folioService.createFolio(token: token, name: cleanName)
        await refreshFolioStateIfNeeded(forceMembers: false)
    }

    func inviteMember(name: String, email: String, password: String) async throws {
        guard isOwner else { throw AppStateError.invalidField("Owner access") }
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !cleanEmail.isEmpty else { throw AppStateError.invalidField("Email") }

        if isInPreviewSession {
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        try await folioService.inviteMember(
            token: token,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            email: cleanEmail,
            password: password
        )
        await refreshFolioStateIfNeeded(forceMembers: true)
    }

    func updateMemberRole(userId: String, role: FolioRole) async throws {
        guard isOwner else { throw AppStateError.invalidField("Owner access") }
        guard !userId.isEmpty else { throw AppStateError.invalidField("Member") }

        if isInPreviewSession {
            folioMembers = folioMembers.map { member in
                guard member.userId == userId else { return member }
                return FolioMember(
                    id: member.id,
                    userId: member.userId,
                    role: role,
                    email: member.email,
                    name: member.name,
                    isActive: member.isActive,
                    createdAt: member.createdAt
                )
            }
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        try await folioService.updateMemberRole(token: token, userId: userId, role: role)
        await refreshFolioStateIfNeeded(forceMembers: true)
    }

    func removeMember(userId: String) async throws {
        guard isOwner else { throw AppStateError.invalidField("Owner access") }
        guard !userId.isEmpty else { throw AppStateError.invalidField("Member") }

        if isInPreviewSession {
            folioMembers.removeAll { $0.userId == userId }
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        try await folioService.removeMember(token: token, userId: userId)
        await refreshFolioStateIfNeeded(forceMembers: true)
    }

    func saveCurrencyPreferences(primary: String, secondary: String?) async throws {
        let cleanPrimary = primary.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanSecondary = secondary?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !cleanPrimary.isEmpty else { throw AppStateError.invalidField("Primary currency") }

        if isInPreviewSession {
            currencyPreferences = CurrencyPreferences(baseCurrency: cleanPrimary, displayCurrency: cleanSecondary)
            availableCurrencies = Self.supportedSettingsCurrencies
            settingsSetup = SettingsSetupState(
                checklistDismissed: settingsSetup.checklistDismissed,
                currencyConfirmed: true
            )
            refreshDerivedDashboardState()
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        try await settingsService.saveCurrencies(token: token, primary: cleanPrimary, secondary: cleanSecondary)
        await refreshDashboardData()
    }

    func saveSelectedCategories() async throws {
        if isInPreviewSession {
            incomeCategories = incomeCategories.map { category in
                MetadataCategory(
                    id: category.id,
                    name: category.name,
                    kind: category.kind,
                    isSystem: category.isSystem,
                    slug: category.slug,
                    isActive: selectedCategoryIds.contains(category.id)
                )
            }
            expenseCategories = expenseCategories.map { category in
                MetadataCategory(
                    id: category.id,
                    name: category.name,
                    kind: category.kind,
                    isSystem: category.isSystem,
                    slug: category.slug,
                    isActive: selectedCategoryIds.contains(category.id)
                )
            }
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        try await settingsService.saveSelectedCategories(token: token, ids: Array(selectedCategoryIds))
        await refreshDashboardData()
    }

    func createCategory(kind: CategoryKind, name: String, group: String? = nil) async throws {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { throw AppStateError.invalidField("Category name") }

        if isInPreviewSession {
            let prefix = kind == .income ? "preview-income" : "preview-expense"
            let slug = cleanName.lowercased().replacingOccurrences(of: " ", with: "-")
            let category = MetadataCategory(
                id: "\(prefix)-\(UUID().uuidString.lowercased())",
                name: cleanName,
                kind: kind.rawValue,
                isSystem: false,
                slug: group.map { "expense-\($0.lowercased())-\(slug)" } ?? "\(kind.rawValue.lowercased())-\(slug)",
                isActive: true
            )
            appendCategory(category)
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        let category = try await settingsService.createCategory(token: token, name: cleanName, kind: kind, group: group)
        appendCategory(category)
    }

    func renameCategory(id: String, name: String) async throws {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty else { throw AppStateError.invalidField("Category") }
        guard !cleanName.isEmpty else { throw AppStateError.invalidField("Category name") }

        if isInPreviewSession {
            updateCategoryLocally(id: id, name: cleanName)
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        let category = try await settingsService.renameCategory(token: token, id: id, name: cleanName)
        replaceCategory(category)
    }

    func createAccount(name: String, category: AccountCategory, currency: String) async throws {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCurrency = currency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !cleanName.isEmpty else { throw AppStateError.invalidField("Account name") }
        guard !cleanCurrency.isEmpty else { throw AppStateError.invalidField("Currency") }

        if isInPreviewSession {
            let account = AccountSummary(
                id: "preview-account-\(UUID().uuidString.lowercased())",
                name: cleanName,
                category: category.rawValue,
                currency: cleanCurrency,
                balance: .init(available: 0)
            )
            accounts.append(account)
            accounts.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        let account = try await accountService.createAccount(
            token: token,
            payload: CreateAccountPayload(name: cleanName, category: category, currency: cleanCurrency)
        )
        accounts.append(account)
        accounts.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func updateAccount(id: String, name: String, currency: String) async throws {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCurrency = currency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !id.isEmpty else { throw AppStateError.invalidField("Account") }
        guard !cleanName.isEmpty else { throw AppStateError.invalidField("Account name") }
        guard !cleanCurrency.isEmpty else { throw AppStateError.invalidField("Currency") }

        if isInPreviewSession {
            if let index = accounts.firstIndex(where: { $0.id == id }) {
                let current = accounts[index]
                accounts[index] = AccountSummary(
                    id: current.id,
                    name: cleanName,
                    category: current.category,
                    currency: cleanCurrency,
                    balance: current.balance
                )
            }
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        let account = try await accountService.updateAccount(
            token: token,
            payload: UpdateAccountPayload(id: id, name: cleanName, currency: cleanCurrency)
        )
        if let index = accounts.firstIndex(where: { $0.id == id }) {
            accounts[index] = account
        }
    }

    func deleteAccount(id: String) async throws {
        guard !id.isEmpty else { throw AppStateError.invalidField("Account") }

        if isInPreviewSession {
            accounts.removeAll { $0.id == id }
            refreshDerivedDashboardState()
            return
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        try await accountService.deleteAccount(token: token, id: id)
        accounts.removeAll { $0.id == id }
        refreshDerivedDashboardState()
    }

    func runIngestion(
        sourceType: IngestionSourceType,
        content: String,
        accountId: String,
        currency: String?,
        dryRun: Bool,
        transactions: [IngestionPreviewSaveRow]? = nil
    ) async throws -> IngestionResponse {
        let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanContent.isEmpty else { throw AppStateError.invalidField("Statement content") }
        guard !accountId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AppStateError.invalidField("Account")
        }
        guard !isInPreviewSession else {
            throw APIClientError.requestFailed(statusCode: 400, message: "Ingestion is unavailable in preview mode.")
        }

        guard let token = authToken else { throw AppStateError.notAuthenticated }
        return try await ingestionService.submit(
            token: token,
            payload: IngestionRequestPayload(
                sourceType: sourceType,
                content: cleanContent,
                accountId: accountId,
                currency: currency?.isEmpty == true ? nil : currency,
                dryRun: dryRun,
                transactions: transactions
            )
        )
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
        selectedCategoryIds = Set((incomeCategories + expenseCategories).map(\.id))
        availableCurrencies = Self.supportedSettingsCurrencies
        availableFolios = [
            FolioOption(id: "preview-folio", name: "Sparrow Preview", role: .owner, isActive: true)
        ]
        folioMembers = []
        refreshDerivedDashboardState()
        dataError = nil

        if activeFolioName == nil || activeFolioName?.isEmpty == true {
            activeFolioName = "Sparrow Preview"
        }
        activeFolio = ActiveFolio(folioId: "preview-folio", folioName: activeFolioName, role: .owner)
        currentFolioRole = .owner
    }

    private func applySettings(_ settings: SettingsMetadataResponse) {
        availableCurrencies = settings.currencies.available
        settingsSetup = settings.setup ?? SettingsSetupState(checklistDismissed: false, currencyConfirmed: false)
        currencyPreferences = CurrencyPreferences(
            baseCurrency: settings.currencies.selected.primary,
            displayCurrency: settings.currencies.selected.secondary
        )
        incomeCategories = settings.categories.income
        expenseCategories = settings.categories.expense
        selectedCategoryIds = Set(
            (settings.categories.income + settings.categories.expense)
                .filter { $0.isActive ?? false }
                .map(\.id)
        )
    }

    private func refreshFolioStateIfNeeded(forceMembers: Bool = false) async {
        guard !isInPreviewSession else { return }
        guard let token = authToken else { return }

        do {
            let folioList = try await folioService.fetchFolios(token: token)
            availableFolios = folioList.folios
            if let activeOption = folioList.folios.first(where: { $0.isActive }) {
                activeFolio = ActiveFolio(folioId: activeOption.id, folioName: activeOption.name, role: activeOption.role)
                activeFolioName = activeOption.name
                currentFolioRole = activeOption.role
            }
        } catch {
            // Keep the last known folio state if refresh fails.
        }

        guard isOwner || forceMembers else {
            folioMembers = []
            return
        }

        do {
            folioMembers = try await folioService.fetchMembers(token: token)
        } catch {
            folioMembers = []
        }
    }

    private func appendCategory(_ category: MetadataCategory) {
        if category.kind.uppercased() == CategoryKind.income.rawValue {
            incomeCategories.append(category)
            incomeCategories.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        } else {
            expenseCategories.append(category)
            expenseCategories.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
        selectedCategoryIds.insert(category.id)
    }

    private func replaceCategory(_ category: MetadataCategory) {
        if category.kind.uppercased() == CategoryKind.income.rawValue {
            if let index = incomeCategories.firstIndex(where: { $0.id == category.id }) {
                incomeCategories[index] = category
            }
        } else if let index = expenseCategories.firstIndex(where: { $0.id == category.id }) {
            expenseCategories[index] = category
        }
        if category.isActive ?? false {
            selectedCategoryIds.insert(category.id)
        } else {
            selectedCategoryIds.remove(category.id)
        }
    }

    private func updateCategoryLocally(id: String, name: String) {
        if let index = incomeCategories.firstIndex(where: { $0.id == id }) {
            let current = incomeCategories[index]
            incomeCategories[index] = MetadataCategory(
                id: current.id,
                name: name,
                kind: current.kind,
                isSystem: current.isSystem,
                slug: current.slug,
                isActive: current.isActive
            )
            return
        }
        if let index = expenseCategories.firstIndex(where: { $0.id == id }) {
            let current = expenseCategories[index]
            expenseCategories[index] = MetadataCategory(
                id: current.id,
                name: name,
                kind: current.kind,
                isSystem: current.isSystem,
                slug: current.slug,
                isActive: current.isActive
            )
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

extension AppState {
    @MainActor
    static func makePreviewState() -> AppState {
        let state = AppState()
        state.enterPreviewMode()
        return state
    }
}
