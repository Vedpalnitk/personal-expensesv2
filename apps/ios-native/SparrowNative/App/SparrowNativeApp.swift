import SwiftUI

private extension UIFont {
    static func roundedSystemFont(ofSize size: CGFloat, weight: UIFont.Weight = .regular) -> UIFont {
        let baseFont = UIFont.systemFont(ofSize: size, weight: weight)
        guard let roundedDescriptor = baseFont.fontDescriptor.withDesign(.rounded) else {
            return baseFont
        }
        return UIFont(descriptor: roundedDescriptor, size: size)
    }
}

@main
struct SparrowNativeApp: App {
    @State private var appState = AppState()

    init() {
        let navTitleFont = UIFont.roundedSystemFont(ofSize: 17, weight: .regular)
        let navLargeTitleFont = UIFont.roundedSystemFont(ofSize: 34, weight: .regular)
        let tabItemFont = UIFont.roundedSystemFont(ofSize: 11, weight: .medium)

        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithTransparentBackground()
        tabAppearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        tabAppearance.backgroundColor = UIColor.white.withAlphaComponent(0.06)
        tabAppearance.shadowColor = UIColor.white.withAlphaComponent(0.12)
        tabAppearance.stackedLayoutAppearance.normal.titleTextAttributes = [.font: tabItemFont]
        tabAppearance.stackedLayoutAppearance.selected.titleTextAttributes = [.font: tabItemFont]
        tabAppearance.inlineLayoutAppearance.normal.titleTextAttributes = [.font: tabItemFont]
        tabAppearance.inlineLayoutAppearance.selected.titleTextAttributes = [.font: tabItemFont]
        tabAppearance.compactInlineLayoutAppearance.normal.titleTextAttributes = [.font: tabItemFont]
        tabAppearance.compactInlineLayoutAppearance.selected.titleTextAttributes = [.font: tabItemFont]

        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
        UITabBar.appearance().unselectedItemTintColor = UIColor.white.withAlphaComponent(0.72)

        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithTransparentBackground()
        navAppearance.backgroundEffect = nil
        navAppearance.backgroundColor = .clear
        navAppearance.shadowColor = .clear
        navAppearance.titleTextAttributes = [.foregroundColor: UIColor.white, .font: navTitleFont]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white, .font: navLargeTitleFont]

        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().tintColor = UIColor.white
    }

    var body: some Scene {
        WindowGroup {
            RootShellView()
                .font(.system(.body, design: .rounded))
                .fontDesign(.rounded)
                .environment(appState)
                .task {
                    await appState.bootstrapIfNeeded()
                }
        }
    }
}
