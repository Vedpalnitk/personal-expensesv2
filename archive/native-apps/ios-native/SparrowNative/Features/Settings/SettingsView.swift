import SwiftUI
import UniformTypeIdentifiers

private enum SettingsNoticeTone {
    case info
    case success
    case error

    var color: Color {
        switch self {
        case .info:
            return LGColor.accent
        case .success:
            return LGColor.success
        case .error:
            return LGColor.danger
        }
    }
}

private struct AccountDraft: Hashable {
    var name: String
    var currency: String
}

private struct IngestionDraftRow: Identifiable, Hashable {
    let id: UUID
    var date: String
    var description: String
    var amountText: String
    var category: IngestionPreviewCategory
    var categoryName: String
    var confidence: Double

    init(row: IngestionPreviewRow) {
        id = UUID()
        date = row.date
        description = row.description
        amountText = Self.formatAmount(row.amount)
        category = row.category
        categoryName = row.categoryName
        confidence = row.confidence
    }

    var parsedAmount: Double? {
        let cleaned = amountText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: "")
        guard let value = Double(cleaned), value.isFinite else { return nil }
        return value
    }

    func toSaveRow(currency: String?) -> IngestionPreviewSaveRow? {
        guard
            let parsedAmount,
            !date.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            !categoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            return nil
        }

        return IngestionPreviewSaveRow(
            date: date.trimmingCharacters(in: .whitespacesAndNewlines),
            description: description.trimmingCharacters(in: .whitespacesAndNewlines),
            amount: parsedAmount,
            category: category,
            categoryName: categoryName.trimmingCharacters(in: .whitespacesAndNewlines),
            currency: currency?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true ? nil : currency
        )
    }

    private static func formatAmount(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.2f", amount)
    }
}

private let primaryExpenseGroup = "Home"
private let expenseGroupOrder = ["Home", "Everyday", "Transport", "Health", "Lifestyle", "Financial", "Other"]
private let settingsHighlightIce = Color(red: 0.498, green: 0.906, blue: 1.0)
private let settingsHighlightMint = Color(red: 0.486, green: 1.0, blue: 0.831)
private let settingsHighlightGold = Color(red: 1.0, green: 0.843, blue: 0.416)
private let settingsHighlightBlue = Color(red: 0.373, green: 0.820, blue: 1.0)
private let settingsSecondaryText = Color.white.opacity(0.90)
private let settingsLabelText = settingsHighlightIce.opacity(0.96)

private enum SettingsRoute: Hashable {
    case profile
    case app
    case currencies
    case accounts
    case categories
    case ingestion

    var title: String {
        switch self {
        case .profile:
            return "Profile & Workspace"
        case .app:
            return "App Preferences"
        case .currencies:
            return "Display & Currency"
        case .accounts:
            return "Accounts"
        case .categories:
            return "Categories"
        case .ingestion:
            return "Import Statements"
        }
    }
}

struct SettingsView: View {
    @Environment(AppState.self) private var appState

    @State private var noticeMessage: String?
    @State private var noticeTone: SettingsNoticeTone = .info
    @State private var isWorking = false

    @State private var selectedFolioId = ""
    @State private var newFolioName = ""
    @State private var memberName = ""
    @State private var memberEmail = ""
    @State private var memberPassword = ""

    @State private var primaryCurrency = "USD"
    @State private var secondaryCurrency = "NONE"

    @State private var accountDrafts: [String: AccountDraft] = [:]
    @State private var newAccountDrafts: [AccountCategory: AccountDraft] = [:]

    @State private var categoryDraftNames: [String: String] = [:]
    @State private var newIncomeCategoryName = ""
    @State private var newExpenseCategoryNames: [String: String] = [:]
    @State private var expandedExpenseGroups: Set<String> = [primaryExpenseGroup]

    @State private var ingestionSourceType: IngestionSourceType = .csv
    @State private var ingestionAccountType: AccountCategory = .savings
    @State private var ingestionAccountId = ""
    @State private var ingestionCurrency = ""
    @State private var ingestionContent = ""
    @State private var ingestionWarnings: [String] = []
    @State private var ingestionRows: [IngestionDraftRow] = []
    @State private var importingFile = false

    private var profileRoleTitle: String {
        appState.currentFolioRole?.title ?? "Member"
    }

    private var allowedAccountCurrencies: [String] {
        let primary = appState.currencyPreferences.baseCurrency
        let secondary = appState.currencyPreferences.displayCurrency
        let values = [primary, secondary].compactMap { value -> String? in
            guard let value, !value.isEmpty else { return nil }
            return value
        }
        let ordered = Array(NSOrderedSet(array: values)) as? [String]
        return ordered?.isEmpty == false ? ordered ?? ["USD"] : [primaryCurrency]
    }

    private var currencyOptions: [String] {
        let options = appState.availableCurrencies.isEmpty ? ["USD"] : appState.availableCurrencies.sorted()
        return options
    }

    private var incomeCategories: [MetadataCategory] {
        appState.incomeCategories.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    private var expenseCategories: [MetadataCategory] {
        appState.expenseCategories.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    private var groupedExpenseCategories: [(group: String, items: [MetadataCategory])] {
        var groups = Dictionary(uniqueKeysWithValues: expenseGroupOrder.map { ($0, [MetadataCategory]()) })

        for category in expenseCategories {
            let group = resolveExpenseGroup(for: category)
            groups[group, default: []].append(category)
        }

        return expenseGroupOrder.compactMap { group in
            guard let items = groups[group], !items.isEmpty else { return nil }
            return (
                group,
                items.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            )
        }
    }

    private var filteredAccounts: [AccountSummary] {
        let allowed = Set(allowedAccountCurrencies)
        return appState.accounts
            .filter { allowed.contains($0.currency) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private var groupedAccounts: [(category: AccountCategory, items: [AccountSummary])] {
        AccountCategory.allCases.map { category in
            (
                category,
                filteredAccounts.filter { $0.category == category.rawValue }
            )
        }
    }

    private var ingestionAccountOptions: [AccountSummary] {
        filteredAccounts.filter { $0.category == ingestionAccountType.rawValue }
    }

    private var activeIncomeCount: Int {
        incomeCategories.filter { appState.selectedCategoryIds.contains($0.id) }.count
    }

    private var activeExpenseCount: Int {
        expenseCategories.filter { appState.selectedCategoryIds.contains($0.id) }.count
    }

    private var canSubmitIngestionPreview: Bool {
        !appState.isInPreviewSession &&
        !ingestionContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !ingestionAccountId.isEmpty
    }

    private var canApproveIngestion: Bool {
        !appState.isInPreviewSession &&
        !ingestionRows.isEmpty &&
        ingestionRows.allSatisfy { $0.toSaveRow(currency: effectiveIngestionCurrency) != nil }
    }

    private var effectiveIngestionCurrency: String? {
        let trimmed = ingestionCurrency.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private var setupStatusText: String {
        if appState.settingsSetup.currencyConfirmed {
            return "Workspace currencies confirmed"
        }
        return "Currency confirmation still pending"
    }

    private var enabledCurrencySummary: String {
        secondaryCurrency == "NONE" ? primaryCurrency : "\(primaryCurrency) + \(secondaryCurrency)"
    }

    private var activeCategorySummary: String {
        "\(activeIncomeCount + activeExpenseCount) active"
    }

    private var syncToken: String {
        [
            appState.activeFolio?.folioId ?? "",
            appState.availableFolios.map(\.id).joined(separator: "|"),
            appState.currencyPreferences.baseCurrency,
            appState.currencyPreferences.displayCurrency ?? "",
            appState.availableCurrencies.joined(separator: "|"),
            appState.accounts.map(\.id).joined(separator: "|"),
            appState.incomeCategories.map(\.id).joined(separator: "|"),
            appState.expenseCategories.map(\.id).joined(separator: "|"),
            appState.isOwner ? "owner" : "member"
        ]
        .joined(separator: "||")
    }

    var body: some View {
        NavigationStack {
            settingsContent
                .navigationTitle("Settings")
        }
        .fileImporter(
            isPresented: $importingFile,
            allowedContentTypes: supportedImportTypes,
            allowsMultipleSelection: false
        ) { result in
            handleImport(result)
        }
        .task(id: syncToken) {
            syncViewState()
        }
        .onChange(of: ingestionAccountType) { _, _ in
            normalizeIngestionAccountSelection()
        }
        .onChange(of: ingestionSourceType) { _, newValue in
            if newValue == .pdf {
                ingestionCurrency = ingestionCurrency.isEmpty ? (effectiveIngestionCurrency ?? "") : ingestionCurrency
            }
        }
    }

    private var settingsContent: some View {
        ZStack {
            LGPageBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    statusBanner
                    settingsOverview
                    settingsIndex
                }
                .padding(16)
                .padding(.bottom, 32)
            }
        }
    }

    @ViewBuilder
    private func settingsDestination(_ route: SettingsRoute) -> some View {
        ZStack {
            LGPageBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    statusBanner
                    switch route {
                    case .profile:
                        profileSection
                    case .app:
                        appSection
                    case .currencies:
                        currencySection
                    case .accounts:
                        accountsSection
                    case .categories:
                        categoriesSection
                    case .ingestion:
                        ingestionSection
                    }
                }
                .padding(16)
                .padding(.bottom, 32)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle(route.title)
    }

    private var settingsOverview: some View {
        LGPanel(variant: .graphite) {
            VStack(alignment: .leading, spacing: 10) {
                Text("CURRENT WORKSPACE")
                    .font(LGTypography.caption.weight(.semibold))
                    .tracking(2.6)
                    .foregroundStyle(settingsLabelText)

                Text(appState.activeFolio?.folioName ?? appState.activeFolioName ?? "Primary folio")
                    .font(LGTypography.cardTitle.weight(.semibold))
                    .foregroundStyle(LGColor.textPrimary)

                VStack(spacing: 8) {
                    SettingsMetricRow(label: "Access", value: appState.isOwner ? "Owner" : profileRoleTitle)
                    SettingsMetricRow(label: "Currencies", value: enabledCurrencySummary)
                    if appState.isOwner {
                        SettingsMetricRow(label: "Accounts", value: "\(filteredAccounts.count)")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var statusBanner: some View {
        if let noticeMessage {
            noticeView(message: noticeMessage, tone: noticeTone)
        } else if let dataError = appState.dataError {
            noticeView(message: dataError, tone: .error)
        }
    }

    private var settingsIndex: some View {
        VStack(spacing: 14) {
            LGPanel(title: "Personal", variant: .cobalt, titleWeight: .semibold) {
                VStack(spacing: 10) {
                    NavigationLink {
                        settingsDestination(.profile)
                    } label: {
                        settingsLinkRow(
                            icon: "person.crop.circle",
                            title: "Profile & Workspace",
                            subtitle: "Identity, folio, and access",
                            badge: appState.isOwner ? "Owner" : profileRoleTitle
                        )
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        settingsDestination(.app)
                    } label: {
                        settingsLinkRow(
                            icon: "switch.2",
                            title: "App Preferences",
                            subtitle: "Appearance and preview data",
                            badge: appState.isNightModeEnabled ? "Night" : "Default"
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if appState.isOwner {
                LGPanel(title: "Workspace Setup", variant: .aurora, titleWeight: .semibold) {
                    VStack(spacing: 10) {
                        NavigationLink {
                            settingsDestination(.currencies)
                        } label: {
                            settingsLinkRow(
                                icon: "dollarsign.circle",
                                title: "Display & Currency",
                                subtitle: "Primary and secondary workspace currencies",
                                badge: enabledCurrencySummary
                            )
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            settingsDestination(.accounts)
                        } label: {
                            settingsLinkRow(
                                icon: "building.columns",
                                title: "Accounts",
                                subtitle: "Savings, deposits, investments, and cards",
                                badge: "\(filteredAccounts.count)"
                            )
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            settingsDestination(.categories)
                        } label: {
                            settingsLinkRow(
                                icon: "square.grid.2x2",
                                title: "Categories",
                                subtitle: "Income and expense organization",
                                badge: activeCategorySummary
                            )
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            settingsDestination(.ingestion)
                        } label: {
                            settingsLinkRow(
                                icon: "tray.and.arrow.down",
                                title: "Import Statements",
                                subtitle: "Review imported rows before saving",
                                badge: appState.isInPreviewSession ? "Preview" : "Import"
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                LGPanel(title: "Workspace Status", variant: .rose, titleWeight: .semibold) {
                    SettingsMetricRow(label: "Setup", value: setupStatusText)
                    SettingsMetricRow(label: "Active income", value: "\(activeIncomeCount)")
                    SettingsMetricRow(label: "Active expense", value: "\(activeExpenseCount)")
                }
            }

            Button(role: .destructive) {
                performTask {
                    await appState.logout()
                }
            } label: {
                actionLabel("Log out", tone: .destructive, fullWidth: true)
            }
            .buttonStyle(.plain)
        }
    }

    private var profileSection: some View {
        VStack(spacing: 14) {
            LGPanel(title: "Profile", variant: .graphite, titleWeight: .semibold) {
                sectionLead("IDENTITY")
                SettingsMetricRow(label: "Name", value: appState.currentUser?.name ?? appState.currentUser?.email ?? "Preview user")
                SettingsMetricRow(label: "Email", value: appState.currentUser?.email ?? "preview@sparrow.local")
                SettingsMetricRow(label: "Role", value: profileRoleTitle)
                SettingsMetricRow(label: "Active folio", value: appState.activeFolio?.folioName ?? appState.activeFolioName ?? "Primary")
            }

            LGPanel(title: "Folio", variant: .cobalt, titleWeight: .semibold) {
                sectionLead("WORKSPACE")
                pickerField(
                    title: "Active folio",
                    selection: $selectedFolioId,
                    options: appState.availableFolios.map { ($0.id, $0.name) },
                    placeholder: "No folios"
                )

                if selectedFolioId != (appState.activeFolio?.folioId ?? "") && !selectedFolioId.isEmpty {
                    Button {
                        let folioId = selectedFolioId
                        performTask(success: "Active folio updated.") {
                            try await appState.switchActiveFolio(to: folioId)
                        }
                    } label: {
                        actionLabel("Switch folio", tone: .primary, fullWidth: true)
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Create folio")
                        .font(LGTypography.control.weight(.semibold))
                        .foregroundStyle(LGColor.textPrimary)

                    TextField("Personal budget, household, project", text: $newFolioName)
                        .glassInputStyle()

                    Button {
                        let draft = newFolioName
                        performTask(success: "Folio created.") {
                            try await appState.createFolio(named: draft)
                            await MainActor.run {
                                newFolioName = ""
                            }
                        }
                    } label: {
                        actionLabel("Create folio", tone: .primary, fullWidth: false)
                    }
                    .buttonStyle(.plain)
                    .disabled(newFolioName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }

            if appState.isOwner {
                LGPanel(title: "Members", variant: .aurora, titleWeight: .semibold) {
                    sectionLead("ACCESS")
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(appState.folioMembers) { member in
                            memberRow(member)
                        }

                        if appState.folioMembers.isEmpty {
                            Text("No members yet.")
                                .font(LGTypography.control)
                                .foregroundStyle(settingsSecondaryText)
                        }
                    }

                    Divider().overlay(.white.opacity(0.12))

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Invite member")
                            .font(LGTypography.control.weight(.semibold))
                            .foregroundStyle(LGColor.textPrimary)

                        TextField("Name", text: $memberName)
                            .glassInputStyle()
                        TextField("Email", text: $memberEmail)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.emailAddress)
                            .glassInputStyle()
                        SecureField("Temporary password", text: $memberPassword)
                            .textInputAutocapitalization(.never)
                            .glassInputStyle()

                        Button {
                            let name = memberName
                            let email = memberEmail
                            let password = memberPassword
                            performTask(success: "Member invited.") {
                                try await appState.inviteMember(name: name, email: email, password: password)
                                await MainActor.run {
                                    memberName = ""
                                    memberEmail = ""
                                    memberPassword = ""
                                }
                            }
                        } label: {
                            actionLabel("Invite member", tone: .primary, fullWidth: false)
                        }
                        .buttonStyle(.plain)
                        .disabled(memberEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }

            Button(role: .destructive) {
                performTask {
                    await appState.logout()
                }
            } label: {
                actionLabel("Log out", tone: .destructive, fullWidth: true)
            }
            .buttonStyle(.plain)
        }
    }

    private var appSection: some View {
        VStack(spacing: 14) {
            LGPanel(title: "Appearance", variant: .midnight, titleWeight: .semibold) {
                Toggle(
                    "Night mode",
                    isOn: Binding(
                        get: { appState.isNightModeEnabled },
                        set: { appState.setNightModeEnabled($0) }
                    )
                )
                .foregroundStyle(LGColor.textPrimary)
                .tint(LGColor.accent)

                SettingsMetricRow(
                    label: "Theme",
                    value: appState.isNightModeEnabled ? "Night gradient" : "Default gradient"
                )
            }

            LGPanel(title: "Preview Data", variant: .graphite, titleWeight: .semibold) {
                Toggle(
                    "Use preview dataset",
                    isOn: Binding(
                        get: { appState.isPreviewDataEnabled },
                        set: { appState.setPreviewDataEnabled($0) }
                    )
                )
                .foregroundStyle(LGColor.textPrimary)
                .tint(LGColor.accent)

                SettingsMetricRow(
                    label: "Session",
                    value: appState.isInPreviewSession ? "Preview data active" : "Signed-in workspace"
                )

                Button {
                    appState.loadPreviewDataNow()
                    showNotice("Preview dataset loaded.", tone: .success)
                } label: {
                    actionLabel("Load preview data", tone: .secondary, fullWidth: true)
                }
                .buttonStyle(.plain)

                if appState.isInPreviewSession {
                    Button {
                        appState.setPreviewDataEnabled(false)
                        performTask {
                            await appState.logout()
                        }
                    } label: {
                        actionLabel("Switch to account sign in", tone: .secondary, fullWidth: true)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var currencySection: some View {
        LGPanel(title: "Currencies", variant: .cobalt, titleWeight: .semibold) {
            sectionLead("CURRENCY")
            Text(setupStatusText)
                .font(LGTypography.meta)
                .foregroundStyle(appState.settingsSetup.currencyConfirmed ? settingsHighlightMint : settingsHighlightGold)

            pickerField(
                title: "Primary currency",
                selection: $primaryCurrency,
                options: currencyOptions.map { ($0, currencyLabel($0)) }
            )

            pickerField(
                title: "Secondary currency",
                selection: $secondaryCurrency,
                options: [("NONE", "None")] + currencyOptions
                    .filter { $0 != primaryCurrency }
                    .map { ($0, currencyLabel($0)) }
            )

            Text("Accounts and dashboard totals use the selected workspace currencies. Account creation is restricted to the same active set.")
                .font(LGTypography.meta)
                .foregroundStyle(settingsSecondaryText)

            Button {
                let primary = primaryCurrency
                let secondary = secondaryCurrency == "NONE" || secondaryCurrency == primary ? nil : secondaryCurrency
                performTask(success: "Currencies saved.") {
                    try await appState.saveCurrencyPreferences(primary: primary, secondary: secondary)
                }
            } label: {
                actionLabel("Save currencies", tone: .primary, fullWidth: true)
            }
            .buttonStyle(.plain)
            .disabled(primaryCurrency.isEmpty)
        }
    }

    private var accountsSection: some View {
        VStack(spacing: 14) {
            ForEach(groupedAccounts, id: \.category.id) { group in
                LGPanel(title: group.category.title, variant: .graphite, titleWeight: .semibold) {
                    sectionLead(group.category.title.uppercased())
                    if group.items.isEmpty {
                        Text("No accounts in this group yet.")
                            .font(LGTypography.control)
                            .foregroundStyle(settingsSecondaryText)
                    } else {
                        VStack(spacing: 10) {
                            ForEach(group.items) { account in
                                accountEditor(account)
                            }
                        }
                    }

                    Divider().overlay(.white.opacity(0.12))

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Add account")
                            .font(LGTypography.control.weight(.semibold))
                            .foregroundStyle(LGColor.textPrimary)

                        TextField("Account name", text: bindingForNewAccountName(group.category))
                            .glassInputStyle()

                        pickerField(
                            title: "Currency",
                            selection: bindingForNewAccountCurrency(group.category),
                            options: allowedAccountCurrencies.map { ($0, currencyLabel($0)) }
                        )

                        Button {
                            let draft = newAccountDrafts[group.category] ?? .init(name: "", currency: allowedAccountCurrencies.first ?? primaryCurrency)
                            performTask(success: "Account created.") {
                                try await appState.createAccount(name: draft.name, category: group.category, currency: draft.currency)
                                await MainActor.run {
                                    newAccountDrafts[group.category] = AccountDraft(name: "", currency: allowedAccountCurrencies.first ?? primaryCurrency)
                                }
                            }
                        } label: {
                            actionLabel("Add account", tone: .primary, fullWidth: false)
                        }
                        .buttonStyle(.plain)
                        .disabled((newAccountDrafts[group.category]?.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
        }
    }

    private var categoriesSection: some View {
        VStack(spacing: 14) {
            LGPanel(title: "Income Categories", variant: .aurora, titleWeight: .semibold) {
                categorySummary(
                    title: "Active",
                    value: "\(activeIncomeCount) of \(incomeCategories.count)"
                )

                VStack(spacing: 10) {
                    ForEach(incomeCategories) { category in
                        categoryEditor(category, group: nil)
                    }
                }

                Divider().overlay(.white.opacity(0.12))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Add income category")
                        .font(LGTypography.control.weight(.semibold))
                        .foregroundStyle(LGColor.textPrimary)

                    TextField("Salary, consulting, reimbursement", text: $newIncomeCategoryName)
                        .glassInputStyle()

                    Button {
                        let name = newIncomeCategoryName
                        performTask(success: "Income category created.") {
                            try await appState.createCategory(kind: .income, name: name)
                            await MainActor.run {
                                newIncomeCategoryName = ""
                            }
                        }
                    } label: {
                        actionLabel("Add income category", tone: .primary, fullWidth: false)
                    }
                    .buttonStyle(.plain)
                    .disabled(newIncomeCategoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }

            ForEach(groupedExpenseCategories, id: \.group) { group in
                LGPanel(
                    title: group.group,
                    subtitle: nil,
                    variant: group.group == primaryExpenseGroup ? .midnight : .graphite,
                    titleWeight: .semibold
                ) {
                    sectionLead(group.group.uppercased())
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            toggleExpenseGroup(group.group)
                        }
                    } label: {
                        HStack {
                            Text(expandedExpenseGroups.contains(group.group) ? "Collapse group" : "Expand group")
                                .font(LGTypography.control.weight(.semibold))
                            Spacer()
                            Image(systemName: expandedExpenseGroups.contains(group.group) ? "chevron.up" : "chevron.down")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(LGColor.textPrimary)
                    }
                    .buttonStyle(.plain)

                    if expandedExpenseGroups.contains(group.group) {
                        VStack(spacing: 10) {
                            ForEach(group.items) { category in
                                categoryEditor(category, group: group.group)
                            }
                        }

                        Divider().overlay(.white.opacity(0.12))

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Add to \(group.group)")
                                .font(LGTypography.control.weight(.semibold))
                                .foregroundStyle(LGColor.textPrimary)

                            TextField("New expense category", text: bindingForNewExpenseCategory(group.group))
                                .glassInputStyle()

                            Button {
                                let name = newExpenseCategoryNames[group.group] ?? ""
                                performTask(success: "Expense category created.") {
                                    try await appState.createCategory(kind: .expense, name: name, group: group.group)
                                    await MainActor.run {
                                        newExpenseCategoryNames[group.group] = ""
                                    }
                                }
                            } label: {
                                actionLabel("Add category", tone: .primary, fullWidth: false)
                            }
                            .buttonStyle(.plain)
                            .disabled((newExpenseCategoryNames[group.group] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                }
            }

            LGPanel(variant: .graphite) {
                SettingsMetricRow(label: "Income", value: "\(activeIncomeCount) active")
                SettingsMetricRow(label: "Expense", value: "\(activeExpenseCount) active")

                Button {
                    performTask(success: "Category selection saved.") {
                        try await appState.saveSelectedCategories()
                    }
                } label: {
                    actionLabel("Save categories", tone: .secondary, fullWidth: true)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var ingestionSection: some View {
        LGPanel(title: "Ingestion", variant: .graphite, titleWeight: .semibold) {
            sectionLead("INGESTION")
            if appState.isInPreviewSession {
                noticeView(message: "Ingestion is unavailable in preview mode. Sign in with a real workspace to import statements.", tone: .info)
            }

            pickerField(
                title: "Source type",
                selection: Binding(
                    get: { ingestionSourceType.rawValue },
                    set: { newValue in
                        if let source = IngestionSourceType(rawValue: newValue) {
                            ingestionSourceType = source
                        }
                    }
                ),
                options: IngestionSourceType.allCases.map { ($0.rawValue, $0.title) }
            )

            pickerField(
                title: "Account type",
                selection: Binding(
                    get: { ingestionAccountType.rawValue },
                    set: { newValue in
                        if let type = AccountCategory(rawValue: newValue) {
                            ingestionAccountType = type
                        }
                    }
                ),
                options: AccountCategory.allCases.map { ($0.rawValue, $0.title) }
            )

            pickerField(
                title: "Account",
                selection: $ingestionAccountId,
                options: ingestionAccountOptions.map { ($0.id, "\($0.name) \u{00B7} \($0.currency)") },
                placeholder: ingestionAccountOptions.isEmpty ? "No accounts in this type" : "Select account"
            )

            pickerField(
                title: "Currency override",
                selection: $ingestionCurrency,
                options: [("", "Use account currency")] + allowedAccountCurrencies.map { ($0, currencyLabel($0)) }
            )

            VStack(alignment: .leading, spacing: 8) {
                Text("Statement content")
                    .font(LGTypography.control.weight(.semibold))
                    .foregroundStyle(LGColor.textPrimary)

                TextField(
                    ingestionSourceType == .pdf ? "Import a PDF statement or paste data URI content" : "Paste statement rows, OFX, or free-form text",
                    text: $ingestionContent,
                    axis: .vertical
                )
                .lineLimit(8, reservesSpace: true)
                .glassInputStyle()

                Button {
                    importingFile = true
                } label: {
                    actionLabel("Import file", tone: .secondary, fullWidth: false)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                Button {
                    submitIngestion(dryRun: true)
                } label: {
                    actionLabel("Dry run ingest", tone: .primary, fullWidth: true)
                }
                .buttonStyle(.plain)
                .disabled(!canSubmitIngestionPreview)

                Button {
                    clearIngestionState()
                } label: {
                    actionLabel("Clear", tone: .secondary, fullWidth: true)
                }
                .buttonStyle(.plain)
            }

            if !ingestionWarnings.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Warnings")
                        .font(LGTypography.control.weight(.semibold))
                        .foregroundStyle(settingsHighlightGold)

                    ForEach(ingestionWarnings, id: \.self) { warning in
                        Text("• \(warning)")
                            .font(LGTypography.meta)
                            .foregroundStyle(LGColor.textPrimary)
                    }
                }
            }

            if !ingestionRows.isEmpty {
                Divider().overlay(.white.opacity(0.12))

                VStack(alignment: .leading, spacing: 10) {
                    Text("Parsed rows")
                        .font(LGTypography.control.weight(.semibold))
                        .foregroundStyle(LGColor.textPrimary)

                    ForEach($ingestionRows) { $row in
                        ingestionRowEditor($row)
                    }

                    Button {
                        approveIngestion()
                    } label: {
                        actionLabel("Approve & Save", tone: .primary, fullWidth: true)
                    }
                    .buttonStyle(.plain)
                    .disabled(!canApproveIngestion)
                }
            }
        }
    }

    private func memberRow(_ member: FolioMember) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(member.displayName)
                        .font(LGTypography.body)
                        .foregroundStyle(LGColor.textPrimary)
                    Text(member.email)
                        .font(LGTypography.control)
                        .foregroundStyle(settingsSecondaryText)
                }
                Spacer()
                statusCapsule(member.role.title)
            }

            HStack(spacing: 8) {
                if member.userId != appState.currentUser?.id {
                    if member.role != .owner {
                        Button {
                            performTask(success: "Ownership transferred.") {
                                try await appState.updateMemberRole(userId: member.userId, role: .owner)
                            }
                        } label: {
                            actionLabel("Transfer ownership", tone: .secondary, fullWidth: false)
                        }
                        .buttonStyle(.plain)
                    }

                    if member.role != .member {
                        Button {
                            performTask(success: "Member role updated.") {
                                try await appState.updateMemberRole(userId: member.userId, role: .member)
                            }
                        } label: {
                            actionLabel("Set member", tone: .secondary, fullWidth: false)
                        }
                        .buttonStyle(.plain)
                    }

                    Button(role: .destructive) {
                        performTask(success: "Member removed.") {
                            try await appState.removeMember(userId: member.userId)
                        }
                    } label: {
                        actionLabel("Remove", tone: .destructive, fullWidth: false)
                    }
                    .buttonStyle(.plain)
                } else {
                    statusCapsule("You")
                }
            }
        }
        .padding(12)
        .background(LGColor.surface10)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(LGColor.border20, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func accountEditor(_ account: AccountSummary) -> some View {
        let draft = accountDrafts[account.id] ?? AccountDraft(name: account.name, currency: account.currency)

        return VStack(alignment: .leading, spacing: 8) {
            TextField("Account name", text: bindingForAccountName(account.id, fallback: draft.name))
                .glassInputStyle()

            pickerField(
                title: "Currency",
                selection: bindingForAccountCurrency(account.id, fallback: draft.currency),
                options: allowedAccountCurrencies.map { ($0, currencyLabel($0)) }
            )

            HStack(spacing: 8) {
                Button {
                    let current = accountDrafts[account.id] ?? AccountDraft(name: account.name, currency: account.currency)
                    performTask(success: "Account updated.") {
                        try await appState.updateAccount(id: account.id, name: current.name, currency: current.currency)
                    }
                } label: {
                    actionLabel("Save", tone: .primary, fullWidth: true)
                }
                .buttonStyle(.plain)

                Button(role: .destructive) {
                    performTask(success: "Account deleted.") {
                        try await appState.deleteAccount(id: account.id)
                    }
                } label: {
                    actionLabel("Delete", tone: .destructive, fullWidth: true)
                }
                .buttonStyle(.plain)
            }

            Text("Balance \(account.balance.available.formatted(.currency(code: account.currency)))")
                .font(LGTypography.caption)
                .foregroundStyle(settingsLabelText)
        }
        .padding(12)
        .background(LGColor.surface10)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(LGColor.border20, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func categoryEditor(_ category: MetadataCategory, group: String?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                Toggle(
                    isOn: Binding(
                        get: { appState.selectedCategoryIds.contains(category.id) },
                        set: { enabled in
                            if enabled {
                                appState.selectedCategoryIds.insert(category.id)
                            } else {
                                appState.selectedCategoryIds.remove(category.id)
                            }
                        }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(category.name)
                            .font(LGTypography.body)
                            .foregroundStyle(LGColor.textPrimary)
                        Text(appState.selectedCategoryIds.contains(category.id) ? "ACTIVE" : "HIDDEN")
                            .font(LGTypography.caption.weight(.semibold))
                            .tracking(1.6)
                            .foregroundStyle(appState.selectedCategoryIds.contains(category.id) ? settingsHighlightMint : settingsSecondaryText)
                    }
                }
                .tint(LGColor.accent)
            }

            TextField("Category name", text: bindingForCategoryName(category))
                .glassInputStyle()

            Button {
                let name = categoryDraftNames[category.id] ?? category.name
                performTask(success: "Category renamed.") {
                    try await appState.renameCategory(id: category.id, name: name)
                }
            } label: {
                actionLabel("Save name", tone: .secondary, fullWidth: false)
            }
            .buttonStyle(.plain)
            .disabled((categoryDraftNames[category.id] ?? category.name).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(12)
        .background(LGColor.surface10)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(LGColor.border20, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func ingestionRowEditor(_ row: Binding<IngestionDraftRow>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("CONFIDENCE \(Int(row.wrappedValue.confidence * 100))%")
                    .font(LGTypography.caption.weight(.semibold))
                    .tracking(1.6)
                    .foregroundStyle(settingsHighlightIce)
                Spacer()
                statusCapsule(row.wrappedValue.category.rawValue)
            }

            TextField("Date", text: row.date)
                .glassInputStyle()
            TextField("Description", text: row.description)
                .glassInputStyle()
            TextField("Amount", text: row.amountText)
                .keyboardType(.decimalPad)
                .glassInputStyle()

            pickerField(
                title: "Type",
                selection: Binding(
                    get: { row.wrappedValue.category.rawValue },
                    set: { newValue in
                        if let category = IngestionPreviewCategory(rawValue: newValue) {
                            row.wrappedValue.category = category
                        }
                    }
                ),
                options: IngestionPreviewCategory.allCases.map { ($0.rawValue, $0.rawValue.capitalized) }
            )

            TextField("Category name", text: row.categoryName)
                .glassInputStyle()
        }
        .padding(12)
        .background(LGColor.surface10)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(LGColor.border20, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func categorySummary(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(LGTypography.caption.weight(.semibold))
                .tracking(1.8)
                .foregroundStyle(settingsLabelText)
            Spacer()
            Text(value)
                .font(LGTypography.control.weight(.semibold))
                .foregroundStyle(LGColor.textPrimary)
        }
    }

    private func sectionLead(_ title: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(LGTypography.caption.weight(.semibold))
                .tracking(2.2)
                .foregroundStyle(settingsLabelText)
        }
    }

    private func settingsLinkRow(
        icon: String,
        title: String,
        subtitle: String,
        badge: String
    ) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(LGColor.surface10)

                Image(systemName: icon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(settingsHighlightIce)
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(LGTypography.control.weight(.semibold))
                    .foregroundStyle(LGColor.textPrimary)
                Text(subtitle)
                    .font(LGTypography.meta)
                    .foregroundStyle(settingsSecondaryText)
            }

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                statusCapsule(badge)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(settingsHighlightIce)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            LinearGradient(
                colors: [
                    .white.opacity(0.14),
                    Color(red: 0.620, green: 0.820, blue: 1.0).opacity(0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.white.opacity(0.18), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func noticeView(message: String, tone: SettingsNoticeTone) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(tone.color)
                .frame(width: 8, height: 8)
                .padding(.top, 6)

            Text(message)
                .font(LGTypography.meta)
                .foregroundStyle(LGColor.textPrimary)

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(LGColor.surface15)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(tone.color.opacity(0.5), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func statusCapsule(_ text: String) -> some View {
        Text(text.uppercased())
            .font(LGTypography.chip.weight(.semibold))
            .tracking(1.0)
            .foregroundStyle(settingsHighlightIce)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(settingsHighlightBlue.opacity(0.12))
            .overlay(
                Capsule().stroke(settingsHighlightIce.opacity(0.34), lineWidth: 1)
            )
            .clipShape(Capsule())
    }

    private func actionLabel(_ text: String, tone: ActionTone, fullWidth: Bool) -> some View {
        Text(text)
            .font(LGTypography.control.weight(.semibold))
            .tracking(0.2)
            .foregroundStyle(.white.opacity(0.96))
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(tone.background)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(tone.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(isWorking ? 0.78 : 1)
    }

    private func pickerField(
        title: String,
        selection: Binding<String>,
        options: [(String, String)],
        placeholder: String? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(LGTypography.caption.weight(.semibold))
                .tracking(1.8)
                .foregroundStyle(settingsLabelText)

            HStack {
                Picker(title, selection: selection) {
                    if let placeholder {
                        Text(placeholder).tag("")
                    }
                    ForEach(options, id: \.0) { option in
                        Text(option.1).tag(option.0)
                    }
                }
                .pickerStyle(.menu)
                .tint(LGColor.textPrimary)

                Spacer(minLength: 0)
            }
            .glassInputStyle()
        }
    }

    private func bindingForAccountName(_ accountId: String, fallback: String) -> Binding<String> {
        Binding(
            get: { accountDrafts[accountId]?.name ?? fallback },
            set: { newValue in
                var draft = accountDrafts[accountId] ?? AccountDraft(name: fallback, currency: accountDrafts[accountId]?.currency ?? allowedAccountCurrencies.first ?? primaryCurrency)
                draft.name = newValue
                accountDrafts[accountId] = draft
            }
        )
    }

    private func bindingForAccountCurrency(_ accountId: String, fallback: String) -> Binding<String> {
        Binding(
            get: { accountDrafts[accountId]?.currency ?? fallback },
            set: { newValue in
                var draft = accountDrafts[accountId] ?? AccountDraft(name: accountDrafts[accountId]?.name ?? "", currency: fallback)
                draft.currency = newValue
                accountDrafts[accountId] = draft
            }
        )
    }

    private func bindingForNewAccountName(_ category: AccountCategory) -> Binding<String> {
        Binding(
            get: { newAccountDrafts[category]?.name ?? "" },
            set: { newValue in
                var draft = newAccountDrafts[category] ?? AccountDraft(name: "", currency: allowedAccountCurrencies.first ?? primaryCurrency)
                draft.name = newValue
                newAccountDrafts[category] = draft
            }
        )
    }

    private func bindingForNewAccountCurrency(_ category: AccountCategory) -> Binding<String> {
        Binding(
            get: { newAccountDrafts[category]?.currency ?? allowedAccountCurrencies.first ?? primaryCurrency },
            set: { newValue in
                var draft = newAccountDrafts[category] ?? AccountDraft(name: "", currency: allowedAccountCurrencies.first ?? primaryCurrency)
                draft.currency = newValue
                newAccountDrafts[category] = draft
            }
        )
    }

    private func bindingForCategoryName(_ category: MetadataCategory) -> Binding<String> {
        Binding(
            get: { categoryDraftNames[category.id] ?? category.name },
            set: { newValue in
                categoryDraftNames[category.id] = newValue
            }
        )
    }

    private func bindingForNewExpenseCategory(_ group: String) -> Binding<String> {
        Binding(
            get: { newExpenseCategoryNames[group] ?? "" },
            set: { newValue in
                newExpenseCategoryNames[group] = newValue
            }
        )
    }

    private func syncViewState() {
        syncFolioState()
        syncCurrencyState()
        syncAccountDrafts()
        syncCategoryDrafts()
        normalizeIngestionAccountSelection()
    }

    private func syncFolioState() {
        selectedFolioId = appState.activeFolio?.folioId ?? appState.availableFolios.first(where: \.isActive)?.id ?? selectedFolioId
    }

    private func syncCurrencyState() {
        primaryCurrency = appState.currencyPreferences.baseCurrency
        secondaryCurrency = appState.currencyPreferences.displayCurrency ?? "NONE"
        if secondaryCurrency == primaryCurrency {
            secondaryCurrency = "NONE"
        }
    }

    private func syncAccountDrafts() {
        let defaultCurrency = allowedAccountCurrencies.first ?? appState.currencyPreferences.baseCurrency
        accountDrafts = Dictionary(uniqueKeysWithValues: filteredAccounts.map { account in
            (
                account.id,
                AccountDraft(name: account.name, currency: account.currency)
            )
        })

        var nextNewDrafts: [AccountCategory: AccountDraft] = [:]
        for category in AccountCategory.allCases {
            let existing = newAccountDrafts[category]
            nextNewDrafts[category] = AccountDraft(
                name: existing?.name ?? "",
                currency: allowedAccountCurrencies.contains(existing?.currency ?? "") ? (existing?.currency ?? defaultCurrency) : defaultCurrency
            )
        }
        newAccountDrafts = nextNewDrafts
    }

    private func syncCategoryDrafts() {
        let categories = incomeCategories + expenseCategories
        categoryDraftNames = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0.name) })

        var nextExpenseDrafts = newExpenseCategoryNames
        for group in expenseGroupOrder {
            if nextExpenseDrafts[group] == nil {
                nextExpenseDrafts[group] = ""
            }
        }
        newExpenseCategoryNames = nextExpenseDrafts

        if expandedExpenseGroups.isEmpty {
            expandedExpenseGroups = groupedExpenseCategories.first(where: { $0.group == primaryExpenseGroup }).map { [$0.group] } ?? []
        }
    }

    private func normalizeIngestionAccountSelection() {
        let options = ingestionAccountOptions
        if options.contains(where: { $0.id == ingestionAccountId }) {
            return
        }
        ingestionAccountId = options.first?.id ?? ""
    }

    private func toggleExpenseGroup(_ group: String) {
        if expandedExpenseGroups.contains(group) {
            expandedExpenseGroups.remove(group)
        } else {
            expandedExpenseGroups.insert(group)
        }
    }

    private func resolveExpenseGroup(for category: MetadataCategory) -> String {
        let slug = (category.slug ?? "").lowercased()
        for group in expenseGroupOrder where group != "Other" {
            let groupSlug = slugify(group)
            if slug.hasPrefix("expense-\(groupSlug)-") {
                return group
            }
        }
        return "Other"
    }

    private func submitIngestion(dryRun: Bool) {
        performTask(success: dryRun ? "Dry run completed." : "Ingestion saved.") {
            let response = try await appState.runIngestion(
                sourceType: ingestionSourceType,
                content: ingestionContent,
                accountId: ingestionAccountId,
                currency: effectiveIngestionCurrency,
                dryRun: dryRun,
                transactions: dryRun ? nil : saveRows()
            )
            await MainActor.run {
                ingestionWarnings = response.warnings ?? []
                if dryRun {
                    ingestionRows = (response.transactions ?? []).map(IngestionDraftRow.init(row:))
                } else {
                    clearIngestionState()
                    if let createdCount = response.createdCount {
                        showNotice("Saved \(createdCount) transactions.", tone: .success)
                    }
                }
            }
        }
    }

    private func approveIngestion() {
        guard canApproveIngestion else {
            showNotice("Resolve incomplete parsed rows before approving.", tone: .error)
            return
        }
        submitIngestion(dryRun: false)
    }

    private func saveRows() -> [IngestionPreviewSaveRow] {
        ingestionRows.compactMap { $0.toSaveRow(currency: effectiveIngestionCurrency) }
    }

    private func clearIngestionState() {
        ingestionContent = ""
        ingestionWarnings = []
        ingestionRows = []
        ingestionCurrency = ""
    }

    private var supportedImportTypes: [UTType] {
        var types: [UTType] = [.pdf, .plainText, .text, .data]
        if let csv = UTType(filenameExtension: "csv") {
            types.append(csv)
        }
        if let ofx = UTType(filenameExtension: "ofx") {
            types.append(ofx)
        }
        return types
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            loadImportedContent(from: url)
        case .failure(let error):
            showError(error)
        }
    }

    private func loadImportedContent(from url: URL) {
        let hasScopedAccess = url.startAccessingSecurityScopedResource()
        defer {
            if hasScopedAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let pathExtension = url.pathExtension.lowercased()
            if pathExtension == "pdf" {
                ingestionSourceType = .pdf
                let data = try Data(contentsOf: url)
                ingestionContent = "data:application/pdf;base64,\(data.base64EncodedString())"
            } else {
                if pathExtension == "csv" {
                    ingestionSourceType = .csv
                } else if pathExtension == "ofx" {
                    ingestionSourceType = .ofx
                } else {
                    ingestionSourceType = .text
                }

                let data = try Data(contentsOf: url)
                if let string = String(data: data, encoding: .utf8) {
                    ingestionContent = string
                } else if let string = String(data: data, encoding: .unicode) {
                    ingestionContent = string
                } else {
                    ingestionContent = String(decoding: data, as: UTF8.self)
                }
            }

            showNotice("Imported \(url.lastPathComponent).", tone: .success)
        } catch {
            showError(error)
        }
    }

    private func currencyLabel(_ code: String) -> String {
        let localeName = Locale.current.localizedString(forCurrencyCode: code) ?? code
        return "\(code) · \(localeName)"
    }

    private func slugify(_ value: String) -> String {
        value
            .lowercased()
            .replacingOccurrences(of: "&", with: "and")
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
    }

    private func performTask(success: String? = nil, operation: @escaping () async throws -> Void) {
        Task {
            await MainActor.run {
                isWorking = true
                noticeMessage = nil
            }

            do {
                try await operation()
                if let success {
                    await MainActor.run {
                        showNotice(success, tone: .success)
                    }
                }
            } catch {
                await MainActor.run {
                    showError(error)
                }
            }

            await MainActor.run {
                isWorking = false
            }
        }
    }

    private func showNotice(_ message: String, tone: SettingsNoticeTone) {
        noticeMessage = message
        noticeTone = tone
    }

    private func showError(_ error: Error) {
        if let localized = error as? LocalizedError, let description = localized.errorDescription {
            showNotice(description, tone: .error)
        } else {
            showNotice("Unable to complete this action right now.", tone: .error)
        }
    }
}

private enum ActionTone {
    case primary
    case secondary
    case destructive

    var background: AnyShapeStyle {
        switch self {
        case .primary:
            return AnyShapeStyle(
                LinearGradient(
                    colors: [LGColor.accent, LGColor.accentAlt],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        case .secondary:
            return AnyShapeStyle(LGColor.surface15)
        case .destructive:
            return AnyShapeStyle(LGColor.danger.opacity(0.42))
        }
    }

    var border: Color {
        switch self {
        case .primary:
            return .white.opacity(0.28)
        case .secondary:
            return LGColor.border20
        case .destructive:
            return LGColor.danger.opacity(0.65)
        }
    }
}

private struct SettingsMetricRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label.uppercased())
                .font(LGTypography.caption.weight(.semibold))
                .tracking(1.6)
                .foregroundStyle(settingsLabelText)
            Spacer()
            Text(value)
                .font(LGTypography.body)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(LGColor.textPrimary)
        }
    }
}

private extension View {
    func glassInputStyle() -> some View {
        self
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(LGColor.surface10)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(LGColor.border20, lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .foregroundStyle(LGColor.textPrimary)
    }
}

#Preview("Settings") {
    SettingsView()
        .environment(AppState.makePreviewState())
}
