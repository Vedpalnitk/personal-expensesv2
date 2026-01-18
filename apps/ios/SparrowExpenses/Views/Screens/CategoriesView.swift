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

    // V5 theme-aware tile variant
    private var tileVariant: DesignTokensV5.Colors.TileVariant {
        isDarkMode ? .graphite : .cobalt
    }

    // V5 accent color
    private var accentCyan: Color { DesignTokensV5.Colors.info }

    var body: some View {
        ZStack {
            // V5 Background
            v5Background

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
                        .font(.title2)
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
                        .fill(accentCyan.opacity(0.1))
                        .frame(width: 250, height: 250)
                        .blur(radius: 70)
                        .offset(x: geo.size.width * 0.6, y: geo.size.height * 0.3)

                    Circle()
                        .fill(DesignTokensV5.Colors.secondary.opacity(0.08))
                        .frame(width: 200, height: 200)
                        .blur(radius: 50)
                        .offset(x: -20, y: geo.size.height * 0.6)
                }
            }
            .ignoresSafeArea()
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
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(category.color)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(category.name)
                    .font(DesignTokensV5.Typography.body)
                    .fontWeight(.medium)
                    .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                Text("\(category.expenses.count) expenses")
                    .font(DesignTokensV5.Typography.labelSmall)
                    .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
            }

            Spacer()

            Text(category.totalExpenses.asCurrency)
                .font(DesignTokensV5.Typography.body)
                .fontWeight(.medium)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode).opacity(0.6))
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: DesignTokensV5.Radius.md)
                .fill(DesignTokensV5.Colors.cardBackground(isDarkMode))
        }
        .clipShape(RoundedRectangle(cornerRadius: DesignTokensV5.Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokensV5.Radius.md)
                .stroke(DesignTokensV5.Colors.cardBorder(isDarkMode), lineWidth: 1)
        )
        .shadow(color: .black.opacity(isDarkMode ? 0.2 : 0.06), radius: 8, x: 0, y: 4)
        .contentShape(Rectangle())
    }

    // MARK: - V5 Empty State
    private var v5EmptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "folder")
                .font(.system(size: 48))
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))

            Text("No Categories")
                .font(DesignTokensV5.Typography.h2)
                .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

            Text("Tap + to create a category")
                .font(DesignTokensV5.Typography.body)
                .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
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
