import SwiftUI

struct QuickActionFormView: View {
    let action: QuickActionType

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var amount = ""
    @State private var debitAmount = ""
    @State private var creditAmount = ""
    @State private var selectedExpenseCategory = ""
    @State private var selectedIncomeCategoryId = ""
    @State private var selectedAccountId = ""
    @State private var selectedFromAccountId = ""
    @State private var selectedToAccountId = ""
    @State private var selectedCurrency = "USD"
    @State private var date = Date()
    @State private var description = ""
    @State private var notes = ""
    @State private var reference = ""
    @State private var recurrence: RecurrenceValue = .none
    @State private var isSaving = false
    @State private var errorMessage: String?

    private var variant: LGPanelVariant {
        switch action {
        case .expense: return .sunset
        case .income: return .aurora
        case .investment: return .cobalt
        case .transfer: return .graphite
        case .remittance: return .rose
        }
    }

    private var expenseCategories: [MetadataCategory] {
        appState.expenseCategories.filter { $0.isActive ?? true }
    }

    private var incomeCategories: [MetadataCategory] {
        appState.incomeCategories.filter { $0.isActive ?? true }
    }

    private var accounts: [AccountSummary] {
        appState.accounts.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private var selectedAccountCurrency: String {
        accounts.first(where: { $0.id == selectedAccountId })?.currency ?? selectedCurrency
    }

    private var transferFromAccount: AccountSummary? {
        accounts.first(where: { $0.id == selectedFromAccountId })
    }

    private var transferToOptions: [AccountSummary] {
        guard let from = transferFromAccount else { return accounts }
        return accounts.filter { $0.id != from.id && $0.currency == from.currency }
    }

    private var remittanceFromOptions: [AccountSummary] {
        let savings = accounts.filter { $0.category.uppercased() == "SAVINGS" }
        return savings.isEmpty ? accounts : savings
    }

    private var remittanceToOptions: [AccountSummary] {
        guard let from = accounts.first(where: { $0.id == selectedFromAccountId }) else {
            return remittanceFromOptions
        }
        return remittanceFromOptions.filter { $0.id != from.id && $0.currency != from.currency }
    }

    private var parsedAmount: Double? {
        Self.parseMoney(amount)
    }

    private var parsedDebitAmount: Double? {
        Self.parseMoney(debitAmount)
    }

    private var parsedCreditAmount: Double? {
        Self.parseMoney(creditAmount)
    }

    private var canSave: Bool {
        switch action {
        case .expense:
            return parsedAmount != nil
                && !selectedExpenseCategory.isEmpty
                && !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .income:
            return parsedAmount != nil
                && !selectedIncomeCategoryId.isEmpty
                && !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .investment:
            return parsedAmount != nil
                && !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .transfer:
            return parsedAmount != nil
                && !selectedFromAccountId.isEmpty
                && !selectedToAccountId.isEmpty
                && selectedFromAccountId != selectedToAccountId
        case .remittance:
            return parsedDebitAmount != nil
                && parsedCreditAmount != nil
                && !selectedFromAccountId.isEmpty
                && !selectedToAccountId.isEmpty
                && selectedFromAccountId != selectedToAccountId
        }
    }

    private var saveTitle: String {
        switch action {
        case .expense: return "Add expense"
        case .income: return "Save income"
        case .investment: return "Save investment"
        case .transfer: return "Save transfer"
        case .remittance: return "Save remittance"
        }
    }

    private var subtitle: String {
        switch action {
        case .expense: return "Log a personal cost"
        case .income: return "Log salary, bonus, or passive intake"
        case .investment: return "Log a contribution or buy"
        case .transfer: return "Move funds between accounts"
        case .remittance: return "Move money across currencies"
        }
    }

    private var rateLabel: String {
        guard
            let debit = parsedDebitAmount, debit > 0,
            let credit = parsedCreditAmount
        else {
            return "Rate: --"
        }
        let rate = credit / debit
        return String(format: "Rate: %.4f", rate)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    VStack(spacing: 14) {
                        LGPanel(title: panelTitle, subtitle: subtitle, variant: variant, titleWeight: .semibold) {
                            switch action {
                            case .expense:
                                expenseForm
                            case .income:
                                incomeForm
                            case .investment:
                                investmentForm
                            case .transfer:
                                transferForm
                            case .remittance:
                                remittanceForm
                            }

                            recurrenceMenuField

                            if let errorMessage {
                                Text(errorMessage)
                                    .font(LGTypography.meta)
                                    .foregroundStyle(LGColor.danger)
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle(panelTitle)
            .task {
                bootstrapDefaults()
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await saveAction() }
                    } label: {
                        if isSaving {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text(saveTitle)
                        }
                    }
                    .fontWeight(.light)
                    .disabled(!canSave || isSaving)
                }
            }
        }
    }

    private var panelTitle: String {
        switch action {
        case .expense: return "New expense"
        case .income: return "New income"
        case .investment: return "New investment"
        case .transfer: return "Transfer"
        case .remittance: return "Remittance"
        }
    }

    private var expenseForm: some View {
        Group {
            dateField(label: "Date")
            selectionMenu(
                label: "Category",
                value: selectedExpenseCategory.isEmpty ? "Select category" : selectedExpenseCategory,
                options: expenseCategories.map { ($0.id, $0.name) },
                onSelect: { _, value in
                    selectedExpenseCategory = value
                    if description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        description = value
                    }
                }
            )
            selectionMenu(
                label: "Account",
                value: accountDisplayName(selectedAccountId),
                options: accounts.map { ($0.id, "\($0.name) · \($0.currency)") },
                onSelect: { id, _ in
                    selectedAccountId = id
                    selectedCurrency = accounts.first(where: { $0.id == id })?.currency ?? selectedCurrency
                }
            )
            moneyField("Amount", text: $amount)
            textField("Description", text: $description, placeholder: "Expense description")
            textField("Notes", text: $notes, placeholder: "Optional details")
        }
    }

    private var incomeForm: some View {
        Group {
            dateField(label: "Received on")
            selectionMenu(
                label: "Category",
                value: incomeDisplayName(selectedIncomeCategoryId),
                options: incomeCategories.map { ($0.id, $0.name) },
                onSelect: { id, value in
                    selectedIncomeCategoryId = id
                    if description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        description = value
                    }
                }
            )
            selectionMenu(
                label: "Account",
                value: accountDisplayName(selectedAccountId),
                options: accountOptionsForIncome,
                onSelect: { id, _ in
                    selectedAccountId = id
                    selectedCurrency = accounts.first(where: { $0.id == id })?.currency ?? selectedCurrency
                }
            )
            moneyField("Amount", text: $amount)
            readonlyField(label: "Currency", value: selectedAccountCurrency)
            textField("Description", text: $description, placeholder: "e.g., Salary - Feb")
            textField("Notes", text: $notes, placeholder: "Optional context")
        }
    }

    private var investmentForm: some View {
        Group {
            dateField(label: "Date")
            selectionMenu(
                label: "Account",
                value: accountDisplayName(selectedAccountId),
                options: accountOptionsForInvestment,
                onSelect: { id, _ in
                    selectedAccountId = id
                    selectedCurrency = accounts.first(where: { $0.id == id })?.currency ?? selectedCurrency
                }
            )
            moneyField("Amount", text: $amount)
            readonlyField(label: "Currency", value: selectedAccountCurrency)
            textField("Description", text: $description, placeholder: "Investment")
            textField("Note", text: $notes, placeholder: "e.g., SIP contribution")
        }
    }

    private var transferForm: some View {
        Group {
            dateField(label: "Date")
            selectionMenu(
                label: "From account",
                value: accountDisplayName(selectedFromAccountId),
                options: accounts.map { ($0.id, "\($0.name) · \($0.currency)") },
                onSelect: { id, _ in
                    selectedFromAccountId = id
                    normalizeTransferTarget()
                }
            )
            selectionMenu(
                label: "To account",
                value: accountDisplayName(selectedToAccountId),
                options: transferToOptions.map { ($0.id, "\($0.name) · \($0.currency)") },
                onSelect: { id, _ in selectedToAccountId = id }
            )
            moneyField("Amount", text: $amount)
            textField("Reference", text: $reference, placeholder: "Optional note")
            textField("Description", text: $description, placeholder: "Optional description")
        }
    }

    private var remittanceForm: some View {
        Group {
            dateField(label: "Date")
            selectionMenu(
                label: "From account",
                value: accountDisplayName(selectedFromAccountId),
                options: remittanceFromOptions.map { ($0.id, "\($0.name) · \($0.currency)") },
                onSelect: { id, _ in
                    selectedFromAccountId = id
                    normalizeRemittanceTarget()
                }
            )
            selectionMenu(
                label: "To account",
                value: accountDisplayName(selectedToAccountId),
                options: remittanceToOptions.map { ($0.id, "\($0.name) · \($0.currency)") },
                onSelect: { id, _ in selectedToAccountId = id }
            )
            moneyField(remittanceDebitLabel, text: $debitAmount)
            moneyField(remittanceCreditLabel, text: $creditAmount)
            readonlyField(label: "Exchange", value: rateLabel)
            textField("Reference", text: $reference, placeholder: "Optional note")
        }
    }

    private var remittanceDebitLabel: String {
        guard let from = accounts.first(where: { $0.id == selectedFromAccountId }) else {
            return "Debit amount"
        }
        return "Debit amount (\(from.currency))"
    }

    private var remittanceCreditLabel: String {
        guard let to = accounts.first(where: { $0.id == selectedToAccountId }) else {
            return "Credit amount"
        }
        return "Credit amount (\(to.currency))"
    }

    private var accountOptionsForIncome: [(String, String)] {
        [("", "Unassigned")] + accounts.map { ($0.id, "\($0.name) · \($0.currency)") }
    }

    private var accountOptionsForInvestment: [(String, String)] {
        [("", "Unassigned")] + accounts.map { ($0.id, "\($0.name) · \($0.currency)") }
    }

    private var recurrenceMenuField: some View {
        selectionMenu(
            label: "Recurrence",
            value: recurrenceLabel(recurrence),
            options: RecurrenceValue.allCases.map { ($0.rawValue, recurrenceLabel($0)) },
            onSelect: { id, _ in
                if let value = RecurrenceValue(rawValue: id) {
                    recurrence = value
                }
            }
        )
    }

    private func recurrenceLabel(_ value: RecurrenceValue) -> String {
        switch value {
        case .none: return "One-time"
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        case .quarterly: return "Quarterly"
        case .yearly: return "Yearly"
        }
    }

    @ViewBuilder
    private func selectionMenu(
        label: String,
        value: String,
        options: [(String, String)],
        onSelect: @escaping (String, String) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(LGColor.textSecondary)
            Menu {
                ForEach(options, id: \.0) { option in
                    Button(option.1) {
                        onSelect(option.0, option.1)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(value)
                        .lineLimit(1)
                        .font(LGTypography.control)
                        .foregroundStyle(LGColor.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(LGTypography.caption.weight(.semibold))
                        .foregroundStyle(LGColor.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(LGColor.surface10)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(LGColor.border20, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    @ViewBuilder
    private func textField(_ label: String, text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(LGColor.textSecondary)
            TextField(placeholder, text: text)
                .glassInputStyle()
        }
    }

    @ViewBuilder
    private func moneyField(_ label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(LGColor.textSecondary)
            TextField("0.00", text: text)
                .keyboardType(.decimalPad)
                .glassInputStyle()
        }
    }

    @ViewBuilder
    private func readonlyField(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(LGColor.textSecondary)
            Text(value)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(LGColor.surface10)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(LGColor.border20, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .foregroundStyle(LGColor.textPrimary)
        }
    }

    @ViewBuilder
    private func dateField(label: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(LGColor.textSecondary)
            DatePicker("", selection: $date, displayedComponents: .date)
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(LGColor.surface10)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(LGColor.border20, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .foregroundStyle(LGColor.textPrimary)
        }
    }

    private func bootstrapDefaults() {
        if selectedAccountId.isEmpty {
            selectedAccountId = accounts.first?.id ?? ""
        }
        if selectedFromAccountId.isEmpty {
            selectedFromAccountId = accounts.first?.id ?? ""
        }
        if selectedToAccountId.isEmpty {
            selectedToAccountId = transferToOptions.first?.id ?? ""
        }
        if selectedExpenseCategory.isEmpty {
            selectedExpenseCategory = expenseCategories.first?.name ?? ""
        }
        if selectedIncomeCategoryId.isEmpty {
            selectedIncomeCategoryId = incomeCategories.first?.id ?? ""
        }
        if description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if action == .expense {
                description = selectedExpenseCategory
            } else if action == .income {
                description = incomeCategories.first(where: { $0.id == selectedIncomeCategoryId })?.name ?? ""
            } else if action == .investment {
                description = "Investment"
            }
        }
        selectedCurrency = accounts.first(where: { $0.id == selectedAccountId })?.currency
            ?? appState.currencyPreferences.baseCurrency
    }

    private func normalizeTransferTarget() {
        if !transferToOptions.contains(where: { $0.id == selectedToAccountId }) {
            selectedToAccountId = transferToOptions.first?.id ?? ""
        }
    }

    private func normalizeRemittanceTarget() {
        if !remittanceToOptions.contains(where: { $0.id == selectedToAccountId }) {
            selectedToAccountId = remittanceToOptions.first?.id ?? ""
        }
    }

    private func accountDisplayName(_ accountId: String) -> String {
        if accountId.isEmpty {
            return "Unassigned"
        }
        guard let account = accounts.first(where: { $0.id == accountId }) else {
            return "Select account"
        }
        return "\(account.name) · \(account.currency)"
    }

    private func incomeDisplayName(_ categoryId: String) -> String {
        incomeCategories.first(where: { $0.id == categoryId })?.name ?? "Select category"
    }

    private func saveAction() async {
        guard canSave else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            switch action {
            case .expense:
                guard let value = parsedAmount else { throw AppStateError.invalidAmount }
                try await appState.createExpense(
                    date: date,
                    description: description,
                    category: selectedExpenseCategory,
                    amount: value,
                    notes: notes,
                    accountId: selectedAccountId.isEmpty ? nil : selectedAccountId,
                    recurrence: recurrence
                )
            case .income:
                guard let value = parsedAmount else { throw AppStateError.invalidAmount }
                let categoryName = incomeCategories.first(where: { $0.id == selectedIncomeCategoryId })?.name ?? "Income"
                try await appState.createIncome(
                    date: date,
                    description: description,
                    categoryId: selectedIncomeCategoryId,
                    categoryName: categoryName,
                    amount: value,
                    notes: notes,
                    accountId: selectedAccountId.isEmpty ? nil : selectedAccountId,
                    currency: selectedAccountCurrency,
                    recurrence: recurrence
                )
            case .investment:
                guard let value = parsedAmount else { throw AppStateError.invalidAmount }
                try await appState.createInvestment(
                    date: date,
                    description: description,
                    amount: value,
                    notes: notes,
                    accountId: selectedAccountId.isEmpty ? nil : selectedAccountId,
                    currency: selectedAccountCurrency,
                    recurrence: recurrence
                )
            case .transfer:
                guard let value = parsedAmount else { throw AppStateError.invalidAmount }
                try await appState.createTransfer(
                    date: date,
                    fromAccountId: selectedFromAccountId,
                    toAccountId: selectedToAccountId,
                    amount: value,
                    reference: reference,
                    description: description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : description,
                    recurrence: recurrence
                )
            case .remittance:
                guard let debit = parsedDebitAmount, let credit = parsedCreditAmount else {
                    throw AppStateError.invalidAmount
                }
                try await appState.createRemittance(
                    date: date,
                    fromAccountId: selectedFromAccountId,
                    toAccountId: selectedToAccountId,
                    debitAmount: debit,
                    creditAmount: credit,
                    reference: reference,
                    recurrence: recurrence
                )
            }
            dismiss()
        } catch {
            if let localized = error as? LocalizedError, let message = localized.errorDescription {
                errorMessage = message
            } else {
                errorMessage = "Unable to save right now."
            }
        }
    }

    private static func parseMoney(_ raw: String) -> Double? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let cleaned = trimmed.replacingOccurrences(of: ",", with: "")
        guard let value = Double(cleaned), value > 0, value.isFinite else { return nil }
        return value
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
