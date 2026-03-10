import SwiftUI

private let ledgerTealLabel = Color(red: 0.498, green: 0.906, blue: 1.0).opacity(0.96)
private let ledgerTealSecondary = Color(red: 0.498, green: 0.906, blue: 1.0).opacity(0.88)
private let ledgerTealMuted = Color(red: 0.498, green: 0.906, blue: 1.0).opacity(0.72)

struct ActivityView: View {
    @Environment(AppState.self) private var appState

    @State private var searchText = ""
    @State private var selectedLedgerTab: LedgerPrimaryTab = .ledger
    @State private var selectedMonthToken = "all"
    @State private var selectedCategory = "all"
    @State private var selectedAccount = "all"
    @State private var selectedCurrency: String?
    @State private var currentPage = 1
    @State private var selectedEntry: LedgerEntry?
    @State private var isFiltersExpanded = false
    @State private var isSortExpanded = false
    @State private var sortOption: LedgerSortOption = .dateNewest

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

    private var appliedFilterCount: Int {
        var count = 0
        if effectiveMonthToken != "all" { count += 1 }
        if effectiveCategory != "all" { count += 1 }
        if effectiveAccount != "all" { count += 1 }
        return count
    }

    private var activeFilterSummary: String? {
        var parts: [String] = []
        if effectiveMonthToken != "all" {
            parts.append("Month: \(activeMonthLabel)")
        }
        if effectiveCategory != "all" {
            parts.append("Category: \(activeCategoryLabel)")
        }
        if effectiveAccount != "all" {
            parts.append("Account: \(activeAccountLabel)")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var entriesInActiveCurrency: [LedgerEntry] {
        let defaultCurrency = appState.currencyPreferences.baseCurrency
        return appState.ledgerEntries.filter { ($0.currency ?? defaultCurrency) == activeCurrency }
    }

    private var filteredEntries: [LedgerEntry] {
        let term = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let filtered = entriesInActiveCurrency
            .filter { entry in
                switch selectedLedgerTab {
                case .ledger:
                    break
                case .expense:
                    guard (entry.kind ?? "").uppercased() == "EXPENSE" else { return false }
                case .income:
                    guard (entry.kind ?? "").uppercased() == "INCOME" else { return false }
                case .investment:
                    guard (entry.kind ?? "").uppercased() == "INVESTMENT" else { return false }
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

        return filtered.sorted { lhs, rhs in
            let lDate = InsightAnalytics.parsedDate(from: lhs.dateLabel) ?? .distantPast
            let rDate = InsightAnalytics.parsedDate(from: rhs.dateLabel) ?? .distantPast
            let lAmount = abs(lhs.signedAmount)
            let rAmount = abs(rhs.signedAmount)

            switch sortOption {
            case .dateNewest:
                if lDate == rDate { return lhs.id > rhs.id }
                return lDate > rDate
            case .dateOldest:
                if lDate == rDate { return lhs.id < rhs.id }
                return lDate < rDate
            case .amountLargest:
                if lAmount == rAmount { return lDate > rDate }
                return lAmount > rAmount
            case .amountSmallest:
                if lAmount == rAmount { return lDate > rDate }
                return lAmount < rAmount
            }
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
                    VStack(spacing: 0) {
                        ledgerControls
                            .padding(.horizontal, 16)
                            .padding(.top, 10)
                            .padding(.bottom, 8)
                            .zIndex(1)

                        LGPanel(variant: .midnight) {

                        if let activeFilterSummary {
                            HStack(spacing: 8) {
                                Text(activeFilterSummary)
                                    .font(LGTypography.caption)
                                    .foregroundStyle(ledgerTealSecondary)
                                    .lineLimit(2)

                                Spacer(minLength: 0)

                                Button("Clear") {
                                    resetStructuredFilters()
                                }
                                .font(LGTypography.caption)
                                .foregroundStyle(LGColor.textPrimary)
                                .buttonStyle(.plain)
                            }
                        }

                        if filteredEntries.isEmpty {
                            Text("No ledger entries match your current filters.")
                                .foregroundStyle(ledgerTealSecondary)
                                .padding(.vertical, 8)
                        } else {
                            HStack {
                                Text(pageSummaryLabel)
                                    .font(LGTypography.amountCompact)
                                    .monospacedDigit()
                                    .foregroundStyle(ledgerTealSecondary)
                                Spacer()
                                HStack(spacing: 8) {
                                    Button {
                                        currentPage = max(1, currentPageValue - 1)
                                    } label: {
                                        Image(systemName: "chevron.left")
                                            .font(LGTypography.caption.weight(.semibold))
                                            .frame(width: 26, height: 26)
                                    }
                                    .buttonStyle(.plain)
                                    .foregroundStyle(currentPageValue > 1 ? LGColor.textPrimary : ledgerTealMuted)
                                    .disabled(currentPageValue <= 1)

                                    Text("\(currentPageValue)/\(totalPages)")
                                        .font(LGTypography.amountCompact)
                                        .monospacedDigit()
                                        .foregroundStyle(ledgerTealSecondary)

                                    Button {
                                        currentPage = min(totalPages, currentPageValue + 1)
                                    } label: {
                                        Image(systemName: "chevron.right")
                                            .font(LGTypography.caption.weight(.semibold))
                                            .frame(width: 26, height: 26)
                                    }
                                    .buttonStyle(.plain)
                                    .foregroundStyle(currentPageValue < totalPages ? LGColor.textPrimary : ledgerTealMuted)
                                    .disabled(currentPageValue >= totalPages)
                                }
                            }

                            LazyVStack(alignment: .leading, spacing: 12) {
                                ForEach(pagedDayGroups) { group in
                                    VStack(alignment: .leading, spacing: 10) {
                                        Text(group.title.uppercased())
                                            .font(LGTypography.caption)
                                            .tracking(1.2)
                                            .foregroundStyle(ledgerTealSecondary)
                                            .padding(.top, 2)

                                        ForEach(group.entries) { entry in
                                            LedgerRow(
                                                entry: entry,
                                                baseCurrency: appState.currencyPreferences.baseCurrency
                                            ) {
                                                selectedEntry = entry
                                            }
                                        }
                                    }
                                    .padding(.vertical, 2)
                                }
                            }
                        }
                    }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 16)
                    }
                }
                .refreshable {
                    await appState.refreshDashboardData()
                }
            }
            .navigationTitle("Ledger")
            .navigationBarTitleDisplayMode(.inline)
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
            .onChange(of: selectedLedgerTab) { _, _ in currentPage = 1 }
            .onChange(of: selectedMonthToken) { _, _ in currentPage = 1 }
            .onChange(of: selectedCategory) { _, _ in currentPage = 1 }
            .onChange(of: selectedAccount) { _, _ in currentPage = 1 }
            .onChange(of: selectedCurrency) { _, _ in currentPage = 1 }
            .onChange(of: searchText) { _, _ in currentPage = 1 }
            .onChange(of: sortOption) { _, _ in currentPage = 1 }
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
            filterValuePill(active: activeMonthLabel)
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
            filterValuePill(active: activeCategoryLabel)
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
            filterValuePill(active: activeAccountLabel)
        }
    }

    private var ledgerControls: some View {
        VStack(spacing: 10) {
            ledgerTypeTabs

            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(LGTypography.control.weight(.semibold))
                        .foregroundStyle(ledgerTealSecondary)
                    TextField("Search", text: $searchText)
                        .font(LGTypography.control)
                        .foregroundStyle(LGColor.textPrimary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(LGColor.surface10)
                .overlay(
                    Capsule()
                        .stroke(LGColor.border20, lineWidth: 1)
                        .allowsHitTesting(false)
                )
                .clipShape(Capsule())

                iconControlPill(
                    systemImage: "line.3.horizontal.decrease.circle",
                    active: isFiltersExpanded || appliedFilterCount > 0,
                    badgeText: appliedFilterCount > 0 ? "\(appliedFilterCount)" : nil,
                    accessibilityLabel: "Filters"
                ) {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        isFiltersExpanded.toggle()
                    }
                }

                iconControlPill(
                    systemImage: "arrow.up.arrow.down.circle",
                    active: isSortExpanded,
                    badgeText: nil,
                    accessibilityLabel: "Sort"
                ) {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        isSortExpanded.toggle()
                    }
                }

                currencySegmentedPill()
            }

            if isFiltersExpanded {
                VStack(alignment: .leading, spacing: 10) {
                    filterRow(label: "Month") { monthMenu }
                    filterRow(label: "Category") { categoryMenu }
                    filterRow(label: "Account") { accountMenu }

                    if appliedFilterCount > 0 {
                        Button("Clear filters") {
                            resetStructuredFilters()
                        }
                        .font(LGTypography.caption)
                        .foregroundStyle(LGColor.textPrimary)
                        .buttonStyle(.plain)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .padding(12)
                .background(LGColor.surface05)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(LGColor.border10, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if isSortExpanded {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(LedgerSortOption.allCases) { option in
                            sortOptionPill(option)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var ledgerTypeTabs: some View {
        HStack(spacing: 6) {
            ForEach(LedgerPrimaryTab.allCases) { tab in
                let isActive = selectedLedgerTab == tab
                Button {
                    guard selectedLedgerTab != tab else { return }
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedLedgerTab = tab
                    }
                } label: {
                    Text(tab.label)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .lgSegmentedItemStyle(active: isActive, accent: ledgerTealLabel)
                }
                .buttonStyle(.plain)
            }
        }
        .lgSegmentedShell()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ledger sections")
        .accessibilityValue(selectedLedgerTab.label)
    }

    private func filterValuePill(active: String) -> some View {
        HStack(spacing: 6) {
            Text(active)
                .font(LGTypography.control)
                .foregroundStyle(LGColor.textPrimary.opacity(0.95))
                .lineLimit(1)
            Image(systemName: "chevron.down")
                .font(LGTypography.caption.weight(.semibold))
                .foregroundStyle(LGColor.textPrimary.opacity(0.85))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LGColor.surface10)
        .overlay(
            Capsule()
                .stroke(LGColor.border20, lineWidth: 1)
        )
        .clipShape(Capsule())
    }

    private func filterRow<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 12) {
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(ledgerTealLabel)
                .frame(width: 72, alignment: .leading)
            content()
        }
    }

    private func iconControlPill(
        systemImage: String,
        active: Bool,
        badgeText: String?,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: systemImage)
                    .font(LGTypography.control.weight(.semibold))
                    .foregroundStyle(active ? LGColor.textPrimary.opacity(0.98) : LGColor.textPrimary.opacity(0.86))
                    .frame(width: 34, height: 34)
                    .background(active ? LGColor.surface20 : LGColor.surface10)
                    .overlay(
                        Capsule()
                            .stroke(active ? LGColor.border30 : LGColor.border20, lineWidth: 1)
                    )
                    .clipShape(Capsule())

                if let badgeText {
                    Text(badgeText)
                        .font(LGTypography.chip)
                        .foregroundStyle(LGColor.textPrimary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Color(red: 0.2, green: 0.82, blue: 0.55).opacity(0.85))
                        .clipShape(Capsule())
                        .offset(x: 5, y: -5)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }

    private func sortOptionPill(_ option: LedgerSortOption) -> some View {
        let isActive = sortOption == option
        return Button {
            sortOption = option
        } label: {
            Text(option.label)
                .font(LGTypography.control)
                .foregroundStyle(isActive ? LGColor.textPrimary.opacity(0.98) : LGColor.textPrimary.opacity(0.84))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isActive ? LGColor.surface20 : LGColor.surface10)
                .overlay(
                    Capsule()
                    .stroke(isActive ? LGColor.border30 : LGColor.border20, lineWidth: 1)
                )
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func resetStructuredFilters() {
        selectedMonthToken = "all"
        selectedCategory = "all"
        selectedAccount = "all"
        currentPage = 1
    }

    private func currencySegmentedPill() -> some View {
        HStack(spacing: 4) {
            ForEach(activeCurrencies, id: \.self) { currency in
                let isActive = currency == activeCurrency
                Button {
                    guard currency != activeCurrency else { return }
                    selectedCurrency = currency
                    selectedMonthToken = "all"
                    selectedCategory = "all"
                    selectedAccount = "all"
                    currentPage = 1
                } label: {
                    Text(currency)
                        .font(LGTypography.control)
                        .tracking(1.0)
                        .foregroundStyle(isActive ? Color(red: 0.78, green: 1.0, blue: 0.88) : LGColor.textPrimary.opacity(0.7))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            isActive
                                ? Color(red: 0.2, green: 0.82, blue: 0.55).opacity(0.2)
                                : Color.clear
                        )
                        .overlay(
                            Capsule()
                                .stroke(
                                    isActive
                                        ? Color(red: 0.2, green: 0.82, blue: 0.55).opacity(0.6)
                                        : Color.clear,
                                    lineWidth: 1
                                )
                        )
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(LGColor.surface10)
        .overlay(
            Capsule()
                .stroke(LGColor.border30, lineWidth: 1)
        )
        .clipShape(Capsule())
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

private enum LedgerPrimaryTab: String, CaseIterable, Identifiable {
    case ledger
    case expense
    case income
    case investment

    var id: String { rawValue }

    var label: String {
        switch self {
        case .ledger: return "Ledger"
        case .expense: return "Expense"
        case .income: return "Income"
        case .investment: return "Investment"
        }
    }
}

private enum LedgerSortOption: String, CaseIterable, Identifiable {
    case dateNewest
    case dateOldest
    case amountLargest
    case amountSmallest

    var id: String { rawValue }

    var label: String {
        switch self {
        case .dateNewest: return "Date newest"
        case .dateOldest: return "Date oldest"
        case .amountLargest: return "Amount largest"
        case .amountSmallest: return "Amount smallest"
        }
    }

    var shortLabel: String {
        switch self {
        case .dateNewest: return "Newest"
        case .dateOldest: return "Oldest"
        case .amountLargest: return "Largest"
        case .amountSmallest: return "Smallest"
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

    private var badgeForeground: Color {
        switch normalizedKind {
        case "INCOME": return Color(red: 0.76, green: 1.0, blue: 0.86)
        case "EXPENSE": return Color(red: 1.0, green: 0.78, blue: 0.76)
        case "INVESTMENT": return Color(red: 0.72, green: 0.92, blue: 1.0)
        case "TRANSFER": return Color(red: 0.75, green: 0.88, blue: 1.0)
        default: return LGColor.textPrimary
        }
    }

    private var badgeBackground: Color {
        switch normalizedKind {
        case "INCOME": return Color(red: 0.16, green: 0.70, blue: 0.46).opacity(0.34)
        case "EXPENSE": return Color(red: 0.88, green: 0.35, blue: 0.38).opacity(0.30)
        case "INVESTMENT": return Color(red: 0.24, green: 0.60, blue: 0.88).opacity(0.30)
        case "TRANSFER": return Color(red: 0.26, green: 0.52, blue: 0.90).opacity(0.28)
        default: return LGColor.surface20
        }
    }

    private var badgeBorder: Color {
        switch normalizedKind {
        case "INCOME": return Color(red: 0.42, green: 0.92, blue: 0.64).opacity(0.64)
        case "EXPENSE": return Color(red: 0.98, green: 0.54, blue: 0.54).opacity(0.62)
        case "INVESTMENT": return Color(red: 0.50, green: 0.78, blue: 0.98).opacity(0.58)
        case "TRANSFER": return Color(red: 0.53, green: 0.74, blue: 0.98).opacity(0.56)
        default: return LGColor.border20
        }
    }

    private var amountColor: Color {
        normalizedKind == "INCOME" ? LGColor.success : LGColor.textPrimary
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
                    Text(entry.description)
                        .font(LGTypography.body)
                        .foregroundStyle(LGColor.textPrimary)
                        .lineLimit(1)

                    Text("\(entry.category) · \(entry.paidBy ?? "Personal")")
                        .font(LGTypography.control)
                        .foregroundStyle(ledgerTealSecondary)
                        .lineLimit(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 8) {
                    HStack(spacing: 8) {
                        Text(formattedAmount(entry.signedAmount, currency: entry.currency))
                            .font(LGTypography.amount)
                            .monospacedDigit()
                            .foregroundStyle(amountColor)
                            .lineLimit(1)

                        Image(systemName: "chevron.right")
                            .font(LGTypography.caption.weight(.semibold))
                            .foregroundStyle(ledgerTealMuted)
                    }

                    Text(kindLabel.uppercased())
                        .font(LGTypography.chip)
                        .tracking(1.1)
                        .foregroundStyle(badgeForeground.opacity(0.95))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(badgeBackground.opacity(0.82))
                        .overlay(
                            Capsule()
                                .stroke(badgeBorder.opacity(0.85), lineWidth: 0.8)
                        )
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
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
        let value = formatter.string(from: NSNumber(value: abs(amount))) ?? "$0"
        return value
    }
}

struct TransactionDetailSheet: View {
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
    @State private var datePickerPresented = false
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
                    LGPanel(variant: .graphite) {
                        VStack(alignment: .leading, spacing: 14) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("TRANSACTION")
                                    .font(LGTypography.caption)
                                    .tracking(2.2)
                                    .foregroundStyle(ledgerTealLabel)
                                Text(kindLabel)
                                    .font(LGTypography.cardTitle.weight(.semibold))
                                    .foregroundStyle(LGColor.textPrimary)
                            }

                            HStack(spacing: 8) {
                                compactMetaPill(value: entry.paidBy ?? "Personal", icon: "person.fill")
                                compactMetaPill(value: entry.currency ?? baseCurrency, icon: "dollarsign.circle.fill")
                            }

                            fieldBlock(label: "Type", isEditable: !(isReadOnly || typeOptions.count == 1)) {
                                Picker("Type", selection: $editedEntryType) {
                                    ForEach(typeOptions) { option in
                                        Text(option.label).tag(option)
                                    }
                                }
                                .pickerStyle(.menu)
                                .transactionInputStyle(isEditable: !(isReadOnly || typeOptions.count == 1))
                                .disabled(isReadOnly || typeOptions.count == 1)
                            }

                            fieldBlock(label: "Date", isEditable: !isReadOnly) {
                                Button {
                                    datePickerPresented = true
                                } label: {
                                    HStack {
                                        Text(Self.displayDateFormatter.string(from: editedDate))
                                            .font(LGTypography.control)
                                            .foregroundStyle(LGColor.textPrimary)
                                        Spacer()
                                        Image(systemName: "calendar")
                                            .font(LGTypography.caption)
                                            .foregroundStyle(ledgerTealSecondary)
                                    }
                                }
                                .buttonStyle(.plain)
                                .transactionInputStyle(isEditable: !isReadOnly)
                                .disabled(isReadOnly)
                            }

                            fieldBlock(label: "Description", isEditable: !isReadOnly) {
                                TextField("Description", text: $editedDescription)
                                    .transactionInputStyle(isEditable: !isReadOnly)
                                    .disabled(isReadOnly)
                            }

                            fieldBlock(label: "Category", isEditable: !isReadOnly) {
                                TextField("Category", text: $editedCategory)
                                    .transactionInputStyle(isEditable: !isReadOnly)
                                    .disabled(isReadOnly)
                            }

                            fieldBlock(label: "Amount", isEditable: !isReadOnly) {
                                TextField("0.00", text: $editedAmount)
                                    .keyboardType(.decimalPad)
                                    .transactionInputStyle(isEditable: !isReadOnly)
                                    .disabled(isReadOnly)
                            }

                            fieldBlock(label: "Notes", isEditable: !isReadOnly) {
                                TextEditor(text: $editedNotes)
                                    .disabled(isReadOnly)
                                    .scrollContentBackground(.hidden)
                                    .transactionEditorStyle(isEditable: !isReadOnly)
                            }

                            if isReadOnly {
                                compactStatusNote("Read-only for transfer rows")
                            }

                            if let errorMessage {
                                compactStatusNote(errorMessage, tone: LGColor.danger)
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(LGColor.textPrimary)
                        .font(LGTypography.control)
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
                        .font(LGTypography.control)
                        .disabled(!canSave)
                    }
                }
            }
            .sheet(isPresented: $datePickerPresented) {
                NavigationStack {
                    ZStack {
                        LGPageBackground()

                        VStack {
                            LGPanel(title: "Select date", variant: .graphite) {
                                DatePicker(
                                    "",
                                    selection: $editedDate,
                                    displayedComponents: .date
                                )
                                .datePickerStyle(.graphical)
                                .labelsHidden()
                                .tint(LGColor.accent)
                            }
                            .padding(16)
                            Spacer()
                        }
                    }
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Close") {
                                datePickerPresented = false
                            }
                            .font(LGTypography.control)
                            .foregroundStyle(LGColor.textPrimary)
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") {
                                datePickerPresented = false
                            }
                            .font(LGTypography.control)
                            .foregroundStyle(LGColor.textPrimary)
                        }
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }

    private func fieldBlock<Content: View>(label: String, isEditable: Bool, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Text(label.uppercased())
                    .font(LGTypography.caption)
                    .tracking(1.8)
                    .foregroundStyle(ledgerTealLabel)

                Spacer(minLength: 8)

                Text(isEditable ? "EDIT" : "LOCKED")
                    .font(LGTypography.caption)
                    .tracking(1.6)
                    .foregroundStyle(isEditable ? ledgerTealSecondary : LGColor.textMuted.opacity(0.8))
            }
            content()
        }
    }

    private func compactMetaPill(value: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(LGTypography.caption)
                .foregroundStyle(ledgerTealSecondary)

            Text(value)
                .font(LGTypography.meta)
                .foregroundStyle(LGColor.textPrimary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func compactStatusNote(_ text: String, tone: Color = ledgerTealSecondary) -> some View {
        Text(text)
            .font(LGTypography.meta)
            .foregroundStyle(tone)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LGColor.surface05)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(LGColor.border10, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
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

    private static let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale.current
        formatter.dateFormat = "MMM d, yyyy"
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
    func transactionInputStyle(isEditable: Bool = true) -> some View {
        self
            .padding(.horizontal, 12)
            .frame(minHeight: 52, alignment: .leading)
            .background(LGColor.surface05)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isEditable ? ledgerTealLabel.opacity(0.24) : LGColor.border10, lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .foregroundStyle(LGColor.textPrimary)
            .opacity(isEditable ? 1 : 0.76)
    }

    func transactionEditorStyle(isEditable: Bool = true) -> some View {
        self
            .frame(minHeight: 104, alignment: .topLeading)
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
            .background(LGColor.surface05)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isEditable ? ledgerTealLabel.opacity(0.24) : LGColor.border10, lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .foregroundStyle(LGColor.textPrimary)
            .opacity(isEditable ? 1 : 0.76)
    }
}
