//
//  SparrowExpensesApp.swift
//  SparrowExpenses
//

import SwiftUI
import SwiftData

@main
struct SparrowExpensesApp: App {
    @AppStorage("appearance") private var appearance = ThemeMode.dark.rawValue
    @StateObject private var authManager = AuthManager.shared

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Expense.self,
            Category.self,
            Budget.self
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    private var colorScheme: ColorScheme? {
        switch ThemeModeStore.sanitized(appearance) {
        case .dark, .night:
            return .dark
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authManager)
                .preferredColorScheme(colorScheme)
        }
        .modelContainer(sharedModelContainer)
    }
}

// MARK: - Root View
struct RootView: View {
    @EnvironmentObject var authManager: AuthManager
    @AppStorage("appearance") private var appearance = ThemeMode.dark.rawValue

    var body: some View {
        Group {
            if authManager.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .environment(\.font, DesignTokensV6.Typography.body)
        .onAppear {
            if appearance == "system" || appearance == "light" {
                appearance = ThemeMode.dark.rawValue
            }
        }
    }
}
