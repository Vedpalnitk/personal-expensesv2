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

    // V5 theme-aware tile variant
    private var tileVariant: DesignTokensV5.Colors.TileVariant {
        isDarkMode ? .graphite : .cobalt
    }

    // V5 accent color
    private var accentCyan: Color { DesignTokensV5.Colors.info }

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
                v5Background

                ScrollView {
                    LazyVStack(spacing: 20) {
                        ForEach(groupedExpenses, id: \.0) { date, expenses in
                            v5ExpenseGroup(date: date, expenses: expenses)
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
                            .font(.title2)
                            .foregroundStyle(accentCyan)
                    }

                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.title3)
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

    // MARK: - V5 Background
    private var v5Background: some View {
        ZStack {
            DesignTokensV5.Colors.backgroundGradient(isDarkMode)
                .ignoresSafeArea()

            GeometryReader { geo in
                if isDarkMode {
                    // Night sky stars for dark mode
                    StarsBackgroundV5()
                        .opacity(0.6)
                } else {
                    // Floating orbs for light mode (blue sky)
                    Circle()
                        .fill(accentCyan.opacity(0.12))
                        .frame(width: 280, height: 280)
                        .blur(radius: 70)
                        .offset(x: geo.size.width * 0.6, y: geo.size.height * 0.2)

                    Circle()
                        .fill(DesignTokensV5.Colors.secondary.opacity(0.1))
                        .frame(width: 200, height: 200)
                        .blur(radius: 50)
                        .offset(x: -30, y: geo.size.height * 0.5)
                }
            }
            .ignoresSafeArea()
        }
    }

    // MARK: - V5 Expense Group
    private func v5ExpenseGroup(date: String, expenses: [Expense]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // Date Header
            Text(date.uppercased())
                .font(DesignTokensV5.Typography.micro)
                .tracking(1.5)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                .padding(.leading, 4)

            // Expenses Card using LayeredTileV5
            LayeredTileV5(variant: tileVariant, depth: .level2, isDarkMode: isDarkMode) {
                VStack(spacing: 0) {
                    ForEach(Array(expenses.enumerated()), id: \.element.id) { index, expense in
                        ExpenseRowViewV5(expense: expense, isDarkMode: isDarkMode)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedExpense = expense
                            }

                        if index < expenses.count - 1 {
                            Divider()
                                .background(DesignTokensV5.Colors.cardBorder(isDarkMode))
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
                .font(.system(size: 48))
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            Text("No Expenses")
                .font(DesignTokensV5.Typography.h2)
                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

            Text("Tap + to add your first expense")
                .font(DesignTokensV5.Typography.body)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ExpensesListView()
        .modelContainer(for: [Expense.self, Category.self], inMemory: true)
}
