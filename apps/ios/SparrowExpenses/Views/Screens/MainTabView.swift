//
//  MainTabView.swift
//  SparrowExpenses
//

import SwiftUI
import UIKit

struct MainTabView: View {
    @State private var selectedTab: Tab = .dashboard
    @Environment(\.colorScheme) var colorScheme

    private var isDarkMode: Bool { colorScheme == .dark }

    init() {
        let attributes = [NSAttributedString.Key.font: DesignTokensV6.Typography.uiFont(size: 11, weight: .regular)]
        UITabBarItem.appearance().setTitleTextAttributes(attributes, for: .normal)
        UITabBarItem.appearance().setTitleTextAttributes(attributes, for: .selected)
        UITabBarItem.appearance().titlePositionAdjustment = UIOffset(horizontal: 0, vertical: -2)
    }

    enum Tab: Hashable {
        case dashboard
        case income
        case expenses
        case budget
        case goals
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    tabItem(label: "Dashboard", systemImage: "chart.xyaxis.line")
                }
                .tag(Tab.dashboard)

            IncomeView()
                .tabItem {
                    tabItem(label: "Income", systemImage: "piggybank", fallback: "banknote")
                }
                .tag(Tab.income)

            ExpensesView()
                .tabItem {
                    tabItem(label: "Expenses", systemImage: "list.clipboard")
                }
                .tag(Tab.expenses)

            NavigationStack {
                BudgetView()
            }
                .tabItem {
                    tabItem(label: "Budget", systemImage: "chart.bar.xaxis")
                }
                .tag(Tab.budget)

            GoalsView()
                .tabItem {
                    tabItem(label: "Goals", systemImage: "target")
                }
                .tag(Tab.goals)
        }
        .tint(DesignTokensV6.Accent.primary(isDarkMode))
    }

    @ViewBuilder
    private func tabItem(label: String, systemImage: String, fallback: String? = nil) -> some View {
        let resolvedSymbol = UIImage(systemName: systemImage) == nil ? (fallback ?? systemImage) : systemImage
        VStack(spacing: 3) {
            Image(systemName: resolvedSymbol)
                .font(.system(size: 16, weight: .light))
            Text(label)
                .font(DesignTokensV6.Typography.tabLabel)
        }
    }
}

#Preview {
    MainTabView()
}
