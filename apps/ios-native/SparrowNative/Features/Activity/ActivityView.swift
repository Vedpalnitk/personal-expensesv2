import SwiftUI

struct ActivityView: View {
    @Environment(AppState.self) private var appState

    @State private var searchText = ""
    @State private var selectedKind: ActivityKindFilter = .all
    @State private var selectedMonthToken = "all"
    @State private var selectedCategory = "all"
    @State private var selectedAccount = "all"
    @State private var selectedCurrency: String?
    @State private var currentPage = 1
    @State private var selectedEntry: LedgerEntry?

    private var activeCurrencies: [String] {
        var currencies = [appState.currencyPreferences.baseCurrency]
        if
            let secondary = appState.currencyPreferences.displayCurrency,
            !secondary.isEmpty,
            secondary != appState.currencyPreferences.baseCurrency
        {
            currencies.append(secondary)
        }
        return currencies
    }

    private var activeCurrency: String {
        if let selectedCurrency, activeCurrencies.contains(selectedCurrency) {
            return selectedCurrency
        }
        return activeCurrencies.first ?? appState.currencyPreferences.baseCurrency
    }

    private var monthOptions: [MonthOption] {
        var labelsByToken: [String: String] = [:]
        for entry in entriesInActiveCurrency {
            guard let date = InsightAnalytics.parsedDate(from: entry.dateLabel) else { continue }
            let token = Self.monthTokenFormatter.string(from: date)
            if labelsByToken[token] == nil {
                labelsByToken[token] = Self.monthDisplayFormatter.string(from: date)
            }
        }

        let dynamicOptions = labelsByToken
            .map { MonthOption(value: $0.key, label: $0.value) }
            .sorted { $0.value > $1.value }
        return [MonthOption(value: "all", label: "All months")] + dynamicOptions
    }

    private var categoryOptions: [FilterOption] {
        let categories = Set(entriesInActiveCurrency.map { $0.category })
        let sorted = categories
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            .map { FilterOption(value: $0, label: $0) }
        return [FilterOption(value: "all", label: "All")] + sorted
    }

    private var accountOptions: [FilterOption] {
        let accounts = Set(entriesInActiveCurrency.map(Self.normalizedAccount(for:)))
        let sorted = accounts
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            .map { FilterOption(value: $0, label: $0) }
        return [FilterOption(value: "all", label: "All")] + sorted
    }

    private var effectiveMonthToken: String {
        monthOptions.contains(where: { $0.value == selectedMonthToken }) ? selectedMonthToken : "all"
    }

    private var activeMonthLabel: String {
        monthOptions.first(where: { $0.value == effectiveMonthToken })?.label ?? "All months"
    }

    private var effectiveCategory: String {
        categoryOptions.contains(where: { $0.value == selectedCategory }) ? selectedCategory : "all"
    }

    private var activeCategoryLabel: String {
        categoryOptions.first(where: { $0.value == effectiveCategory })?.label ?? "All"
    }

    private var effectiveAccount: String {
        accountOptions.contains(where: { $0.value == selectedAccount }) ? selectedAccount : "all"
    }

    private var activeAccountLabel: String {
        accountOptions.first(where: { $0.value == effectiveAccount })?.label ?? "All"
    }

    private var entriesInActiveCurrency: [LedgerEntry] {
        let defaultCurrency = appState.currencyPreferences.baseCurrency
        return appState.ledgerEntries.filter { ($0.currency ?? defaultCurrency) == activeCurrency }
    }

    private var filteredEntries: [LedgerEntry] {
        let term = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return entriesInActiveCurrency
            .filter { entry in
                if selectedKind != .all {
                    switch selectedKind {
                    case .expense:
                        guard (entry.kind ?? "").uppercased() == "EXPENSE" else { return false }
                    case .income:
                        guard (entry.kind ?? "").uppercased() == "INCOME" else { return false }
                    case .investment:
                        guard (entry.kind ?? "").uppercased() == "INVESTMENT" else { return false }
                    case .transfer:
                        guard (entry.kind ?? "").uppercased() == "TRANSFER" else { return false }
                    case .all:
                        break
                    }
                }

                if effectiveMonthToken != "all" {
                    guard
                        let date = InsightAnalytics.parsedDate(from: entry.dateLabel),
                        Self.monthTokenFormatter.string(from: date) == effectiveMonthToken
                    else {
                        return false
                    }
                }

                if effectiveCategory != "all", entry.category != effectiveCategory {
                    return false
                }

                if effectiveAccount != "all", Self.normalizedAccount(for: entry) != effectiveAccount {
                    return false
                }

                guard !term.isEmpty else { return true }
                return entry.description.lowercased().contains(term)
                    || entry.category.lowercased().contains(term)
                    || (entry.notes?.lowercased().contains(term) ?? false)
                    || (entry.paidBy?.lowercased().contains(term) ?? false)
            }
            .sorted { lhs, rhs in
                let lDate = InsightAnalytics.parsedDate(from: lhs.dateLabel) ?? .distantPast
                let rDate = InsightAnalytics.parsedDate(from: rhs.dateLabel) ?? .distantPast
                if lDate == rDate { return lhs.id > rhs.id }
                return lDate > rDate
            }
    }

    private var totalPages: Int {
        let pages = Int(ceil(Double(filteredEntries.count) / Double(Self.pageSize)))
        return max(1, pages)
    }

    private var currentPageValue: Int {
        min(max(1, currentPage), totalPages)
    }

    private var pagedEntries: [LedgerEntry] {
        guard !filteredEntries.isEmpty else { return [] }
        let start = (currentPageValue - 1) * Self.pageSize
        let end = min(start + Self.pageSize, filteredEntries.count)
        guard start < end else { return [] }
        return Array(filteredEntries[start..<end])
    }

    private var pagedDayGroups: [DayGroup] {
        let grouped = Dictionary(grouping: pagedEntries) { entry -> Date in
            let date = InsightAnalytics.parsedDate(from: entry.dateLabel) ?? .distantPast
            return Self.calendar.startOfDay(for: date)
        }

        return grouped.keys.sorted(by: >).map { day in
            DayGroup(
                id: Self.dayTokenFormatter.string(from: day),
                title: Self.dayHeaderFormatter.string(from: day),
                entries: grouped[day] ?? []
            )
        }
    }

    private var pageSummaryLabel: String {
        guard !filteredEntries.isEmpty else { return "0 of 0" }
        let start = (currentPageValue - 1) * Self.pageSize + 1
        let end = min(currentPageValue * Self.pageSize, filteredEntries.count)
        return "\(start)-\(end) of \(filteredEntries.count)"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    VStack(spacing: 14) {
                        LGPanel(title: "Ledger", subtitle: "Ledger timeline with currency context", variant: .midnight) {
                            HStack {
                                Text("Currency")
                                    .font(.caption2)
                                    .foregroundStyle(LGColor.textSecondary)
                                Spacer()
                                currencySwitchPill()
                            }

                            TextField("Search description or category", text: $searchText)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(LGColor.surface10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(LGColor.border20, lineWidth: 1)
                                        .allowsHitTesting(false)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .foregroundStyle(.white)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(ActivityKindFilter.allCases) { kind in
                                        kindFilterPill(kind)
                                    }
                                }
                                .padding(.vertical, 2)
                            }

                            HStack {
                                Text("Month")
                                    .font(.caption2)
                                    .foregroundStyle(LGColor.textSecondary)
                                Spacer()
                                monthMenu
                            }

                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Category")
                                        .font(.caption2)
                                        .foregroundStyle(LGColor.textSecondary)
                                    categoryMenu
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Account")
                                        .font(.caption2)
                                        .foregroundStyle(LGColor.textSecondary)
                                    accountMenu
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }

                        LGPanel(title: "Transactions", subtitle: activeMonthLabel, variant: .midnight) {
                            if filteredEntries.isEmpty {
                                Text("No ledger entries match your current filters.")
                                    .foregroundStyle(LGColor.textSecondary.opacity(0.85))
                            } else {
                                HStack {
                                    Text(pageSummaryLabel)
                                        .font(.caption2.weight(.light))
                                        .foregroundStyle(LGColor.textSecondary)
                                    Spacer()
                                    HStack(spacing: 8) {
                                        Button {
                                            currentPage = max(1, currentPageValue - 1)
                                        } label: {
                                            Image(systemName: "chevron.left")
                                                .font(.caption.weight(.semibold))
                                                .frame(width: 26, height: 26)
                                        }
                                        .buttonStyle(.plain)
                                        .foregroundStyle(currentPageValue > 1 ? LGColor.textPrimary : LGColor.textSecondary.opacity(0.5))
                                        .disabled(currentPageValue <= 1)

                                        Text("\(currentPageValue)/\(totalPages)")
                                            .font(.caption2.weight(.light))
                                            .foregroundStyle(LGColor.textSecondary)

                                        Button {
                                            currentPage = min(totalPages, currentPageValue + 1)
                                        } label: {
                                            Image(systemName: "chevron.right")
                                                .font(.caption.weight(.semibold))
                                                .frame(width: 26, height: 26)
                                        }
                                        .buttonStyle(.plain)
                                        .foregroundStyle(currentPageValue < totalPages ? LGColor.textPrimary : LGColor.textSecondary.opacity(0.5))
                                        .disabled(currentPageValue >= totalPages)
                                    }
                                }

                                LazyVStack(alignment: .leading, spacing: 12) {
                                    ForEach(pagedDayGroups) { group in
                                        VStack(alignment: .leading, spacing: 8) {
                                            Text(group.title.uppercased())
                                                .font(.caption2.weight(.light))
                                                .tracking(1.2)
                                                .foregroundStyle(LGColor.textSecondary.opacity(0.9))

                                            ForEach(group.entries) { entry in
                                                LedgerRow(
                                                    entry: entry,
                                                    baseCurrency: appState.currencyPreferences.baseCurrency
                                                ) {
                                                    selectedEntry = entry
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                }
                .refreshable {
                    await appState.refreshDashboardData()
                }
            }
            .navigationTitle("Ledger")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if appState.isRefreshingData {
                        ProgressView()
                            .tint(.white)
                    }
                }
            }
            .task {
                if appState.ledgerEntries.isEmpty {
                    await appState.refreshDashboardData()
                }
            }
            .onChange(of: selectedKind) { _, _ in currentPage = 1 }
            .onChange(of: selectedMonthToken) { _, _ in currentPage = 1 }
            .onChange(of: selectedCategory) { _, _ in currentPage = 1 }
            .onChange(of: selectedAccount) { _, _ in currentPage = 1 }
            .onChange(of: selectedCurrency) { _, _ in currentPage = 1 }
            .onChange(of: searchText) { _, _ in currentPage = 1 }
            .sheet(item: $selectedEntry) { entry in
                TransactionDetailSheet(
                    entry: entry,
                    baseCurrency: appState.currencyPreferences.baseCurrency
                )
            }
        }
    }

    private var monthMenu: some View {
        Menu {
            ForEach(monthOptions) { option in
                Button(option.label) {
                    selectedMonthToken = option.value
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(activeMonthLabel)
                    .font(.caption2.weight(.light))
                    .foregroundStyle(LGColor.textPrimary)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(LGColor.textSecondary.opacity(0.95))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(LGColor.surface10)
            .overlay(
                Capsule()
                    .stroke(LGColor.border20, lineWidth: 1)
            )
            .clipShape(Capsule())
        }
    }

    private var categoryMenu: some View {
        Menu {
            ForEach(categoryOptions) { option in
                Button(option.label) {
                    selectedCategory = option.value
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(activeCategoryLabel)
                    .font(.caption2.weight(.light))
                    .foregroundStyle(LGColor.textPrimary)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(LGColor.textSecondary.opacity(0.95))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LGColor.surface10)
            .overlay(
                Capsule()
                    .stroke(LGColor.border20, lineWidth: 1)
            )
            .clipShape(Capsule())
        }
    }

    private var accountMenu: some View {
        Menu {
            ForEach(accountOptions) { option in
                Button(option.label) {
                    selectedAccount = option.value
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(activeAccountLabel)
                    .font(.caption2.weight(.light))
                    .foregroundStyle(LGColor.textPrimary)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(LGColor.textSecondary.opacity(0.95))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LGColor.surface10)
            .overlay(
                Capsule()
                    .stroke(LGColor.border20, lineWidth: 1)
            )
            .clipShape(Capsule())
        }
    }

    private func kindFilterPill(_ kind: ActivityKindFilter) -> some View {
        let isActive = selectedKind == kind
        return Button {
            selectedKind = kind
        } label: {
            Text(kind.label)
                .font(.caption2.weight(.light))
                .tracking(0.8)
                .foregroundStyle(isActive ? LGColor.textPrimary : LGColor.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(isActive ? LGColor.surface20 : LGColor.surface10)
                .overlay(
                    Capsule()
                        .stroke(isActive ? LGColor.border30 : LGColor.border20, lineWidth: 1)
                )
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func currencySwitchPill() -> some View {
        Button {
            switchCurrency()
        } label: {
            HStack(spacing: 6) {
                Text(activeCurrency)
                    .font(.caption2.weight(.light))
                    .tracking(1.0)
                    .foregroundStyle(LGColor.textPrimary)

                Image(systemName: "arrow.left.arrow.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(LGColor.textSecondary.opacity(0.95))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(LGColor.surface10)
            .overlay(
                Capsule()
                    .stroke(LGColor.border30, lineWidth: 1)
            )
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func switchCurrency() {
        guard activeCurrencies.count > 1 else { return }
        guard let currentIndex = activeCurrencies.firstIndex(of: activeCurrency) else {
            selectedCurrency = activeCurrencies.first
            selectedMonthToken = "all"
            selectedCategory = "all"
            selectedAccount = "all"
            currentPage = 1
            return
        }

        let nextIndex = (currentIndex + 1) % activeCurrencies.count
        selectedCurrency = activeCurrencies[nextIndex]
        selectedMonthToken = "all"
        selectedCategory = "all"
        selectedAccount = "all"
        currentPage = 1
    }

    private static func normalizedAccount(for entry: LedgerEntry) -> String {
        let raw = entry.paidBy?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (raw?.isEmpty == false ? raw! : "Unassigned")
    }

    private static let calendar = Calendar(identifier: .gregorian)
    private static let monthTokenFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM"
        return formatter
    }()

    private static let monthDisplayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale.current
        formatter.dateFormat = "MMM yyyy"
        return formatter
    }()

    private static let dayTokenFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let dayHeaderFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale.current
        formatter.dateFormat = "EEE, MMM d"
        return formatter
    }()

    private static let pageSize = 10
}

private enum ActivityKindFilter: String, CaseIterable, Identifiable {
    case all
    case expense
    case income
    case investment
    case transfer

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "All"
        case .expense: return "Expense"
        case .income: return "Income"
        case .investment: return "Investment"
        case .transfer: return "Transfer"
        }
    }
}

private struct FilterOption: Identifiable {
    let value: String
    let label: String

    var id: String { value }
}

private struct MonthOption: Identifiable {
    let value: String
    let label: String

    var id: String { value }
}

private struct DayGroup: Identifiable {
    let id: String
    let title: String
    let entries: [LedgerEntry]
}

private struct LedgerRow: View {
    let entry: LedgerEntry
    let baseCurrency: String
    var onTap: (() -> Void)?

    private var normalizedKind: String {
        (entry.kind ?? "EXPENSE").uppercased()
    }

    private var kindLabel: String {
        switch normalizedKind {
        case "INCOME": return "Income"
        case "EXPENSE": return "Expense"
        case "INVESTMENT": return "Investment"
        case "TRANSFER": return "Transfer"
        default: return "Entry"
        }
    }

    private var kindTint: Color {
        switch normalizedKind {
        case "INCOME": return LGColor.success
        case "EXPENSE": return LGColor.danger
        case "INVESTMENT": return LGColor.accentAlt
        case "TRANSFER": return LGColor.accent
        default: return LGColor.textSecondary
        }
    }

    private var amountColor: Color {
        entry.signedAmount >= 0 ? LGColor.success : LGColor.textPrimary
    }

    var body: some View {
        Button {
            onTap?()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Circle()
                    .fill(kindTint.opacity(0.8))
                    .frame(width: 7, height: 7)
                    .padding(.top, 8)

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(entry.description)
                            .font(.subheadline.weight(.light))
                            .foregroundStyle(LGColor.textPrimary)
                            .lineLimit(1)

                        Text(kindLabel.uppercased())
                            .font(.caption2.weight(.light))
                            .tracking(1.0)
                            .foregroundStyle(kindTint)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(kindTint.opacity(0.14))
                            .clipShape(Capsule())
                    }

                    Text("\(entry.category) · \(entry.paidBy ?? "Personal")")
                        .font(.caption)
                        .foregroundStyle(LGColor.textMuted)
                        .lineLimit(1)
                }

                Spacer()

                HStack(spacing: 8) {
                    Text(formattedAmount(entry.signedAmount, currency: entry.currency))
                        .font(.subheadline.weight(.light))
                        .foregroundStyle(amountColor)
                        .lineLimit(1)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LGColor.textSecondary.opacity(0.75))
                }
            }
            .padding(12)
            .background(LGColor.surface05)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(LGColor.border10, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func formattedAmount(_ amount: Double, currency: String?) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency ?? baseCurrency
        let prefix = amount >= 0 ? "+" : "-"
        let value = formatter.string(from: NSNumber(value: abs(amount))) ?? "$0"
        return "\(prefix)\(value)"
    }
}

private struct TransactionDetailSheet: View {
    let entry: LedgerEntry
    let baseCurrency: String

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var editedDate: Date
    @State private var editedEntryType: EditableLedgerType
    @State private var editedDescription: String
    @State private var editedCategory: String
    @State private var editedAmount: String
    @State private var editedNotes: String
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(entry: LedgerEntry, baseCurrency: String) {
        self.entry = entry
        self.baseCurrency = baseCurrency

        _editedDate = State(initialValue: InsightAnalytics.parsedDate(from: entry.dateLabel) ?? Date())
        _editedEntryType = State(initialValue: EditableLedgerType.fromLedgerKind(entry.kind))
        _editedDescription = State(initialValue: entry.description)
        _editedCategory = State(initialValue: entry.category)
        _editedAmount = State(initialValue: Self.initialAmountString(from: abs(entry.amount)))
        _editedNotes = State(initialValue: entry.notes ?? "")
    }

    private var normalizedKind: String {
        (entry.kind ?? "EXPENSE").uppercased()
    }

    private var isReadOnly: Bool {
        normalizedKind == "TRANSFER"
    }

    private var kindLabel: String {
        switch normalizedKind {
        case "INCOME": return "Income"
        case "EXPENSE": return "Expense"
        case "INVESTMENT": return "Investment"
        case "TRANSFER": return "Transfer"
        default: return "Entry"
        }
    }

    private var normalizedNotes: String? {
        let trimmed = editedNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private var parsedAmount: Double? {
        let trimmed = editedAmount.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if let parsed = Self.decimalParser.number(from: trimmed)?.doubleValue, parsed > 0 {
            return parsed
        }

        let fallback = trimmed.replacingOccurrences(of: ",", with: "")
        if let parsed = Double(fallback), parsed > 0 {
            return parsed
        }

        return nil
    }

    private var canSave: Bool {
        !isReadOnly
            && !isSaving
            && !editedDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !editedCategory.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && parsedAmount != nil
    }

    private var typeOptions: [EditableLedgerType] {
        switch normalizedKind {
        case "INCOME":
            return [.income]
        case "INVESTMENT":
            return [.investment]
        case "TRANSFER":
            return [.expense]
        default:
            return EditableLedgerType.allowedEditableTypes
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    LGPanel(title: "Transaction details", subtitle: kindLabel, variant: .graphite) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Type")
                                .font(.caption2.weight(.light))
                                .foregroundStyle(LGColor.textSecondary)
                            Picker("Type", selection: $editedEntryType) {
                                ForEach(typeOptions) { option in
                                    Text(option.label).tag(option)
                                }
                            }
                            .pickerStyle(.menu)
                            .transactionInputStyle(disabled: isReadOnly || typeOptions.count == 1)
                            .disabled(isReadOnly || typeOptions.count == 1)

                            if normalizedKind == "EXPENSE" {
                                Text("Conversion to income/investment works for statement-backed expense rows.")
                                    .font(.caption2)
                                    .foregroundStyle(LGColor.textSecondary.opacity(0.8))
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Date")
                                .font(.caption2.weight(.light))
                                .foregroundStyle(LGColor.textSecondary)
                            DatePicker("", selection: $editedDate, displayedComponents: .date)
                                .labelsHidden()
                                .disabled(isReadOnly)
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

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Description")
                                .font(.caption2.weight(.light))
                                .foregroundStyle(LGColor.textSecondary)
                            TextField("Description", text: $editedDescription)
                                .transactionInputStyle(disabled: isReadOnly)
                                .disabled(isReadOnly)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Category")
                                .font(.caption2.weight(.light))
                                .foregroundStyle(LGColor.textSecondary)
                            TextField("Category", text: $editedCategory)
                                .transactionInputStyle(disabled: isReadOnly)
                                .disabled(isReadOnly)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Amount (\(entry.currency ?? baseCurrency))")
                                .font(.caption2.weight(.light))
                                .foregroundStyle(LGColor.textSecondary)
                            TextField("0.00", text: $editedAmount)
                                .keyboardType(.decimalPad)
                                .transactionInputStyle(disabled: isReadOnly)
                                .disabled(isReadOnly)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Notes")
                                .font(.caption2.weight(.light))
                                .foregroundStyle(LGColor.textSecondary)
                            TextEditor(text: $editedNotes)
                                .frame(minHeight: 88)
                                .disabled(isReadOnly)
                                .scrollContentBackground(.hidden)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(LGColor.surface10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(LGColor.border20, lineWidth: 1)
                                        .allowsHitTesting(false)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .foregroundStyle(LGColor.textPrimary)
                                .opacity(isReadOnly ? 0.7 : 1)
                        }

                        HStack(spacing: 10) {
                            detailCapsule(label: "Account", value: entry.paidBy ?? "Personal")
                            detailCapsule(label: "Currency", value: entry.currency ?? baseCurrency)
                        }

                        if isReadOnly {
                            Text("Transfer rows are read-only to match web behavior.")
                                .font(.caption)
                                .foregroundStyle(LGColor.textSecondary)
                        }

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(LGColor.danger)
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Transaction")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(LGColor.textPrimary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if !isReadOnly {
                        Button {
                            Task { await saveChanges() }
                        } label: {
                            if isSaving {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Save")
                            }
                        }
                        .foregroundStyle(LGColor.textPrimary)
                        .disabled(!canSave)
                    }
                }
            }
        }
    }

    private func detailCapsule(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased())
                .font(.caption2.weight(.light))
                .tracking(1.0)
                .foregroundStyle(LGColor.textSecondary.opacity(0.85))
            Text(value)
                .font(.footnote.weight(.light))
                .foregroundStyle(LGColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(LGColor.surface10)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(LGColor.border20, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func saveChanges() async {
        guard let amount = parsedAmount else {
            errorMessage = "Enter a valid amount greater than zero."
            return
        }

        errorMessage = nil
        isSaving = true
        defer { isSaving = false }

        do {
            try await appState.updateLedgerEntry(
                id: entry.id,
                entryType: editedEntryType.rawValue,
                date: editedDate,
                description: editedDescription,
                category: editedCategory,
                amount: amount,
                notes: normalizedNotes
            )
            dismiss()
        } catch {
            if let localized = error as? LocalizedError, let description = localized.errorDescription {
                errorMessage = description
            } else {
                errorMessage = "Unable to save this transaction."
            }
        }
    }

    private static func initialAmountString(from amount: Double) -> String {
        decimalFormatter.string(from: NSNumber(value: amount)) ?? String(format: "%.2f", amount)
    }

    private static let decimalFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    private static let decimalParser: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.generatesDecimalNumbers = true
        return formatter
    }()
}

private enum EditableLedgerType: String, CaseIterable, Identifiable {
    case expense = "EXPENSE"
    case income = "INCOME"
    case investment = "INVESTMENT"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .expense: return "Expense"
        case .income: return "Income"
        case .investment: return "Investment"
        }
    }

    static var allowedEditableTypes: [EditableLedgerType] {
        [.expense, .income, .investment]
    }

    static func fromLedgerKind(_ raw: String?) -> EditableLedgerType {
        switch (raw ?? "").uppercased() {
        case "INCOME":
            return .income
        case "INVESTMENT":
            return .investment
        default:
            return .expense
        }
    }
}

private extension View {
    func transactionInputStyle(disabled: Bool = false) -> some View {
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
            .opacity(disabled ? 0.7 : 1)
    }
}
