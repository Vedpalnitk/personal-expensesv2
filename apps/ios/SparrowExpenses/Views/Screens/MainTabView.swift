//
//  MainTabView.swift
//  SparrowExpenses
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Tab = .dashboard
    @Environment(\.colorScheme) var colorScheme

    private var isDarkMode: Bool { colorScheme == .dark }

    init() {
        let attributes = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 10, weight: .semibold)]
        UITabBarItem.appearance().setTitleTextAttributes(attributes, for: .normal)
        UITabBarItem.appearance().setTitleTextAttributes(attributes, for: .selected)
        UITabBarItem.appearance().titlePositionAdjustment = UIOffset(horizontal: 0, vertical: -2)
    }

    enum Tab: Hashable {
        case dashboard
        case income
        case expenses
        case moneyflow
        case goals
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    tabItem(label: "Dashboard", systemImage: "chart.line.uptrend.xyaxis")
                }
                .tag(Tab.dashboard)

            IncomeView()
                .tabItem {
                    tabItem(label: "Income", systemImage: "piggybank")
                }
                .tag(Tab.income)

            ExpensesView()
                .tabItem {
                    tabItem(label: "Expenses", systemImage: "list.clipboard")
                }
                .tag(Tab.expenses)

            MoneyFlowView()
                .tabItem {
                    tabItem(label: "Moneyflow", systemImage: "arrow.left.arrow.right")
                }
                .tag(Tab.moneyflow)

            GoalsView()
                .tabItem {
                    tabItem(label: "Goals", systemImage: "target")
                }
                .tag(Tab.goals)
        }
        .tint(Color(hex: "38bdf8") ?? .cyan)
    }

    @ViewBuilder
    private func tabItem(label: String, systemImage: String) -> some View {
        VStack(spacing: 3) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .regular))
            Text(label)
                .font(.system(size: 10, weight: .semibold))
        }
    }
}

#Preview {
    MainTabView()
}
