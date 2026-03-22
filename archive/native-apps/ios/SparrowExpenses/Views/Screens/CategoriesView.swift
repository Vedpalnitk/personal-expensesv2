//
//  CategoriesView.swift
//  SparrowExpenses
//
//  Updated with V5 Design System - Day/Night Theme

import SwiftUI
import SwiftData

struct CategoriesView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var categories: [Category]

    @State private var showingAddCategory = false
    @State private var editingCategory: Category?

    private var isDarkMode: Bool { colorScheme == .dark }

    private var accentCyan: Color { DesignTokensV6.Accent.primary(isDarkMode) }

    var body: some View {
        ZStack {
            // V5 Background
            V6Background(isDarkMode: isDarkMode)

            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(categories) { category in
                        v5CategoryRow(category: category)
                            .onTapGesture {
                                editingCategory = category
                            }
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Categories")
        .toolbarColorScheme(isDarkMode ? .dark : .light, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddCategory = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(DesignTokensV6.Typography.title2)
                        .foregroundStyle(accentCyan)
                }
            }
        }
        .sheet(isPresented: $showingAddCategory) {
            AddCategoryView()
        }
        .sheet(item: $editingCategory) { category in
            EditCategoryView(category: category)
        }
        .overlay {
            if categories.isEmpty {
                v5EmptyState
            }
        }
    }

    // MARK: - V5 Category Row
    private func v5CategoryRow(category: Category) -> some View {
        HStack(spacing: 14) {
            // Category Icon
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            category.color.opacity(isDarkMode ? 0.35 : 0.30),
                            category.color.opacity(isDarkMode ? 0.15 : 0.12)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: category.icon)
                        .font(DesignTokensV6.Typography.custom(size: 18, weight: .light))
                        .foregroundStyle(category.color)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(category.name)
                    .font(DesignTokensV6.Typography.body)
                    .fontWeight(.light)
                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                Text("\(category.expenses.count) expenses")
                    .font(DesignTokensV6.Typography.label)
                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
            }

            Spacer()

            Text(category.totalExpenses.asCurrency)
                .font(DesignTokensV6.Typography.body)
                .fontWeight(.light)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

            Image(systemName: "chevron.right")
                .font(DesignTokensV6.Typography.custom(size: 12, weight: .light))
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode).opacity(0.6))
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md)
                .fill(DesignTokensV6.Colors.cardBackground(isDarkMode))
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md)
                .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
        )
        .shadow(color: .black.opacity(isDarkMode ? 0.2 : 0.06), radius: 8, x: 0, y: 4)
        .contentShape(Rectangle())
    }

    // MARK: - V5 Empty State
    private var v5EmptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "folder")
                .font(DesignTokensV6.Typography.custom(size: 48, weight: .regular))
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

            Text("No Categories")
                .font(DesignTokensV6.Typography.h2)
                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

            Text("Tap + to create a category")
                .font(DesignTokensV6.Typography.body)
                .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func deleteCategories(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(categories[index])
        }
    }
}

#Preview {
    NavigationStack {
        CategoriesView()
    }
    .modelContainer(for: [Category.self, Expense.self], inMemory: true)
}
