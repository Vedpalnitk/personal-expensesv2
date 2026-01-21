//
//  SettingsView.swift
//  SparrowExpenses
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("currency") private var currency = "USD"
    @AppStorage("enableNotifications") private var enableNotifications = true
    @AppStorage("appearance") private var appearance = "system"
    @State private var showingLogoutAlert = false

    private var isDarkMode: Bool { colorScheme == .dark }
    private var accentCyan: Color { DesignTokensV6.Accent.primary(isDarkMode) }

    var body: some View {
        NavigationStack {
            ZStack {
                V6Background(isDarkMode: isDarkMode)

                List {
                // User Account Section
                if let user = authManager.currentUser {
                    Section("Account") {
                        HStack(spacing: 12) {
                            Image(systemName: "person.circle.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(accentCyan)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(user.name ?? "User")
                                    .font(DesignTokensV6.Typography.headline)
                                Text(user.email)
                                    .font(DesignTokensV6.Typography.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("General") {
                    Picker("Currency", selection: $currency) {
                        Text("USD ($)").tag("USD")
                        Text("EUR (\u{20AC})").tag("EUR")
                        Text("GBP (\u{00A3})").tag("GBP")
                        Text("JPY (\u{00A5})").tag("JPY")
                    }

                    Picker("Appearance", selection: $appearance) {
                        Text("System").tag("system")
                        Text("Light").tag("light")
                        Text("Dark").tag("dark")
                    }
                }

                Section("Notifications") {
                    Toggle("Enable Notifications", isOn: $enableNotifications)

                    if enableNotifications {
                        NavigationLink("Notification Settings") {
                            NotificationSettingsView()
                        }
                    }
                }

                Section("Data") {
                    NavigationLink {
                        CategoriesView()
                    } label: {
                        Label("Manage Categories", systemImage: "folder")
                    }

                    NavigationLink {
                        BudgetsView()
                    } label: {
                        Label("Budgets", systemImage: "chart.bar")
                    }
                }

                Section {
                    NavigationLink {
                        DesignSystemV7View()
                    } label: {
                        HStack {
                            Label("Design System", systemImage: "circle.lefthalf.filled")

                            Spacer()

                            Text("v7")
                                .font(DesignTokensV6.Typography.caption)
                                .fontWeight(.light)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    LinearGradient(
                                        colors: [.cyan, .blue],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ).opacity(0.5),
                                    in: Capsule()
                                )
                                .foregroundStyle(.white)
                        }
                    }

                    NavigationLink {
                        DesignSystemV6View()
                    } label: {
                        HStack {
                            Label("Design System", systemImage: "sparkles")

                            Spacer()

                            Text("v6")
                                .font(DesignTokensV6.Typography.caption)
                                .fontWeight(.light)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    LinearGradient(
                                        colors: [.orange, .cyan],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ).opacity(0.35),
                                    in: Capsule()
                                )
                                .foregroundStyle(.orange)
                        }
                    }

                    NavigationLink {
                        DesignSystemV5View()
                    } label: {
                        HStack {
                            Label("Design System", systemImage: "moon.stars.fill")

                            Spacer()

                            Text("v5")
                                .font(DesignTokensV6.Typography.caption)
                                .fontWeight(.light)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    LinearGradient(
                                        colors: [.indigo, .cyan],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ).opacity(0.4),
                                    in: Capsule()
                                )
                                .foregroundStyle(.cyan)
                        }
                    }

                    NavigationLink {
                        DesignSystemV4View()
                    } label: {
                        HStack {
                            Label("Design System", systemImage: "square.3.layers.3d.fill")

                            Spacer()

                            Text("v4")
                                .font(DesignTokensV6.Typography.caption)
                                .fontWeight(.light)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    LinearGradient(
                                        colors: [.cyan, .blue],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ).opacity(0.2),
                                    in: Capsule()
                                )
                                .foregroundStyle(.cyan)
                        }
                    }

                    NavigationLink {
                        DesignSystemV3View()
                    } label: {
                        HStack {
                            Label("Design System", systemImage: "drop.fill")

                            Spacer()

                            Text("v3")
                                .font(DesignTokensV6.Typography.caption)
                                .fontWeight(.light)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    LinearGradient(
                                        colors: [.indigo, .purple],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ).opacity(0.2),
                                    in: Capsule()
                                )
                                .foregroundStyle(.indigo)
                        }
                    }

                    NavigationLink {
                        DesignSystemV2View()
                    } label: {
                        HStack {
                            Label("Design System", systemImage: "sparkles")

                            Spacer()

                            Text("v2")
                                .font(DesignTokensV6.Typography.caption)
                                .fontWeight(.light)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.cyan.opacity(0.15), in: Capsule())
                                .foregroundStyle(.cyan)
                        }
                    }

                    NavigationLink {
                        DesignSystemView()
                    } label: {
                        HStack {
                            Label("Design System", systemImage: "paintbrush.fill")

                            Spacer()

                            Text("v1")
                                .font(DesignTokensV6.Typography.caption)
                                .fontWeight(.light)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.gray.opacity(0.15), in: Capsule())
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Design")
                } footer: {
                    Text("V7: Bright sky light mode with graphite glass dark mode. V6: Web platform glass panels and pastel gradients. V5: Day/Night theme with blue sky light mode and night sky dark mode.")
                }

                Section("About") {
                    LabeledContent("Version", value: "1.0.0")
                    LabeledContent("Build", value: "1")

                    Link(destination: URL(string: "https://example.com/privacy")!) {
                        Text("Privacy Policy")
                    }

                    Link(destination: URL(string: "https://example.com/terms")!) {
                        Text("Terms of Service")
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showingLogoutAlert = true
                    } label: {
                        HStack {
                            Spacer()
                            Text("Sign Out")
                                .fontWeight(.light)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .alert("Sign Out", isPresented: $showingLogoutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Sign Out", role: .destructive) {
                    Task {
                        try? await AuthService.shared.logout()
                    }
                }
            } message: {
                Text("Are you sure you want to sign out?")
                }
                .scrollContentBackground(.hidden)
                .listRowBackground(DesignTokensV6.Colors.cardBackground(isDarkMode))
            }
        }
    }
}

struct NotificationSettingsView: View {
    @AppStorage("dailyReminder") private var dailyReminder = false
    @AppStorage("weeklyReport") private var weeklyReport = true
    @AppStorage("budgetAlerts") private var budgetAlerts = true

    var body: some View {
        List {
            Section {
                Toggle("Daily Expense Reminder", isOn: $dailyReminder)
                Toggle("Weekly Spending Report", isOn: $weeklyReport)
                Toggle("Budget Alerts", isOn: $budgetAlerts)
            } footer: {
                Text("Receive notifications when you're approaching or exceed your budget limits.")
            }
        }
        .navigationTitle("Notifications")
    }
}

struct BudgetsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var budgets: [Budget]

    @State private var showingAddBudget = false

    var body: some View {
        List {
            ForEach(budgets) { budget in
                VStack(alignment: .leading, spacing: 4) {
                    Text(budget.periodString)
                        .font(DesignTokensV6.Typography.headline)

                    HStack {
                        Text("Budget:")
                        Spacer()
                        Text(budget.amount.asCurrency)
                            .fontWeight(.light)
                    }
                    .font(DesignTokensV6.Typography.subheadline)
                    .foregroundStyle(.secondary)
                }
            }
            .onDelete(perform: deleteBudgets)
        }
        .navigationTitle("Budgets")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddBudget = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
            }
        }
        .sheet(isPresented: $showingAddBudget) {
            AddBudgetView()
        }
        .overlay {
            if budgets.isEmpty {
                ContentUnavailableView(
                    "No Budgets",
                    systemImage: "chart.bar",
                    description: Text("Tap + to set a monthly budget")
                )
            }
        }
    }

    private func deleteBudgets(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(budgets[index])
        }
    }
}

struct AddBudgetView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var amount = ""
    @State private var selectedDate = Date()

    private var isValid: Bool {
        Double(amount) != nil && Double(amount)! > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text(Locale.current.currencySymbol ?? "$")
                            .foregroundStyle(.secondary)
                        TextField("Budget Amount", text: $amount)
                            .keyboardType(.decimalPad)
                    }

                    DatePicker(
                        "Month",
                        selection: $selectedDate,
                        displayedComponents: .date
                    )
                }
            }
            .navigationTitle("New Budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveBudget()
                    }
                    .fontWeight(.light)
                    .disabled(!isValid)
                }
            }
        }
    }

    private func saveBudget() {
        guard let amountValue = Double(amount) else { return }

        let (month, year) = selectedDate.monthYear

        let budget = Budget(
            amount: amountValue,
            month: month,
            year: year
        )

        modelContext.insert(budget)
        dismiss()
    }
}

#Preview {
    SettingsView()
        .environmentObject(AuthManager.shared)
        .modelContainer(for: [Budget.self, Category.self], inMemory: true)
}
