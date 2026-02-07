import SwiftUI

enum RootTab: String, CaseIterable, Hashable {
    case home = "Home"
    case activity = "Ledger"
    case insights = "Insights"
    case plan = "Plan"
    case settings = "Settings"

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .activity: return "list.bullet.rectangle.portrait.fill"
        case .insights: return "chart.xyaxis.line"
        case .plan: return "target"
        case .settings: return "gearshape.fill"
        }
    }
}

struct RootShellView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        switch appState.sessionPhase {
        case .checking:
            ZStack {
                LGPageBackground()
                ProgressView("Restoring session...")
                    .tint(.white)
                    .foregroundStyle(.white)
            }
        case .unauthenticated:
            LoginView()
        case .authenticated:
            MainTabScaffold()
        }
    }
}

private struct MainTabScaffold: View {
    @Environment(AppState.self) private var appState

    private var showsFAB: Bool {
        appState.selectedTab != .settings
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView(selection: Bindable(appState).selectedTab) {
                HomeView()
                    .tabItem { Label(RootTab.home.rawValue, systemImage: RootTab.home.systemImage) }
                    .tag(RootTab.home)

                ActivityView()
                    .tabItem { Label(RootTab.activity.rawValue, systemImage: RootTab.activity.systemImage) }
                    .tag(RootTab.activity)

                InsightsView()
                    .tabItem { Label(RootTab.insights.rawValue, systemImage: RootTab.insights.systemImage) }
                    .tag(RootTab.insights)

                PlanView()
                    .tabItem { Label(RootTab.plan.rawValue, systemImage: RootTab.plan.systemImage) }
                    .tag(RootTab.plan)

                SettingsView()
                    .tabItem { Label(RootTab.settings.rawValue, systemImage: RootTab.settings.systemImage) }
                    .tag(RootTab.settings)
            }
            .tint(LGColor.accent)

            if showsFAB {
                LGFloatingActionButton {
                    appState.openQuickActions()
                }
                .padding(.trailing, 20)
                .padding(.bottom, 20)
            }
        }
        .sheet(isPresented: Bindable(appState).quickActionPresented) {
            QuickActionSheet()
                .presentationDetents([.fraction(0.45), .medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: Bindable(appState).activeQuickAction) { quickAction in
            QuickActionFormView(action: quickAction)
                .presentationDetents([.large])
        }
    }
}
