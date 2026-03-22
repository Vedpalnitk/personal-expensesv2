//
//  ExpensesListView.swift
//  SparrowExpenses
//
//  Updated with V5 Design System - Day/Night Theme

import SwiftUI
import SwiftData

struct ExpensesListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]

    @State private var showingAddExpense = false
    @State private var showingProfile = false
    @State private var searchText = ""
    @State private var selectedExpense: Expense?

    private var isDarkMode: Bool { colorScheme == .dark }

    private var accentCyan: Color { DesignTokensV6.Accent.primary(isDarkMode) }

    private var filteredExpenses: [Expense] {
        if searchText.isEmpty {
            return expenses
        }
        return expenses.filter { expense in
            expense.title.localizedCaseInsensitiveContains(searchText) ||
            expense.category?.name.localizedCaseInsensitiveContains(searchText) == true
        }
    }

    private var groupedExpenses: [(String, [Expense])] {
        let grouped = Dictionary(grouping: filteredExpenses) { expense in
            expense.date.formatted(as: "MMMM d, yyyy")
        }
        return grouped.sorted { $0.value.first?.date ?? Date() > $1.value.first?.date ?? Date() }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // V5 Background
                V6Background(isDarkMode: isDarkMode)

                ScrollView {
                    LazyVStack(spacing: 20) {
                        ForEach(groupedExpenses, id: \.0) { date, expenses in
                            v6ExpenseGroup(date: date, expenses: expenses)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Expenses")
            .toolbarColorScheme(isDarkMode ? .dark : .light, for: .navigationBar)
            .searchable(text: $searchText, prompt: "Search expenses")
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        showingAddExpense = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(DesignTokensV6.Typography.title2)
                            .foregroundStyle(accentCyan)
                    }

                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(DesignTokensV6.Typography.title3)
                            .foregroundStyle(accentCyan)
                    }
                }
            }
            .sheet(isPresented: $showingAddExpense) {
                AddExpenseView()
            }
            .sheet(isPresented: $showingProfile) {
                SettingsView()
            }
            .sheet(item: $selectedExpense) { expense in
                ExpenseDetailView(expense: expense)
            }
            .overlay {
                if expenses.isEmpty {
                    v5EmptyState
                }
            }
        }
    }

    private func v6ExpenseGroup(date: String, expenses: [Expense]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // Date Header
            Text(date.uppercased())
                .font(DesignTokensV6.Typography.micro)
                .tracking(1.5)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                .padding(.leading, 4)

            GlassPanelV6(isDarkMode: isDarkMode, variant: .graphite) {
                VStack(spacing: 0) {
                    ForEach(Array(expenses.enumerated()), id: \.element.id) { index, expense in
                        ExpenseRowViewV5(expense: expense, isDarkMode: isDarkMode)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedExpense = expense
                            }

                        if index < expenses.count - 1 {
                            Divider()
                                .background(DesignTokensV6.Colors.glassBorder(isDarkMode))
                                .padding(.leading, 52)
                        }
                    }
                }
            }
        }
    }

    // MARK: - V5 Empty State
    private var v5EmptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(DesignTokensV6.Typography.custom(size: 48, weight: .regular))
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

            Text("No Expenses")
                .font(DesignTokensV6.Typography.h2)
                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

            Text("Tap + to add your first expense")
                .font(DesignTokensV6.Typography.body)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ExpensesListView()
        .modelContainer(for: [Expense.self, Category.self], inMemory: true)
}
