//
//  MainTabView.swift
//  SparrowExpenses
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Tab = .dashboard
    @Environment(\.colorScheme) var colorScheme

    private var isDarkMode: Bool { colorScheme == .dark }

    enum Tab: Hashable {
        case dashboard
        case expenses
        case analytics
        case settings
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "house.fill")
                }
                .tag(Tab.dashboard)

            ExpensesListView()
                .tabItem {
                    Label("Expenses", systemImage: "list.bullet.rectangle.fill")
                }
                .tag(Tab.expenses)

            AnalyticsView()
                .tabItem {
                    Label("Analytics", systemImage: "chart.pie.fill")
                }
                .tag(Tab.analytics)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(Tab.settings)
        }
        .tint(Color(hex: "38bdf8") ?? .cyan)
    }
}

#Preview {
    MainTabView()
}
