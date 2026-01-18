//
//  MoneyFlowView.swift
//  SparrowExpenses
//

import SwiftUI

struct MoneyFlowView: View {
    @Environment(\.colorScheme) private var colorScheme

    @State private var showingProfile = false

    private var isDarkMode: Bool { colorScheme == .dark }

    private var accentCyan: Color { DesignTokensV5.Colors.info }

    var body: some View {
        NavigationStack {
            ZStack {
                v5Background

                VStack(spacing: 12) {
                    Text("Moneyflow")
                        .font(DesignTokensV5.Typography.h2)
                        .foregroundStyle(DesignTokensV5.Colors.foreground(isDarkMode))

                    Text("Flow insights are coming soon.")
                        .font(DesignTokensV5.Typography.bodySmall)
                        .foregroundStyle(DesignTokensV5.Colors.muted(isDarkMode))
                }
                .padding()
            }
            .navigationTitle("Moneyflow")
            .toolbarColorScheme(isDarkMode ? .dark : .light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.title3)
                            .foregroundStyle(accentCyan)
                    }
                }
            }
            .sheet(isPresented: $showingProfile) {
                SettingsView()
            }
        }
    }

    private var v5Background: some View {
        ZStack {
            DesignTokensV5.Colors.backgroundGradient(isDarkMode)
                .ignoresSafeArea()

            GeometryReader { geo in
                if isDarkMode {
                    StarsBackgroundV5()
                        .opacity(0.6)
                } else {
                    Circle()
                        .fill(accentCyan.opacity(0.12))
                        .frame(width: 260, height: 260)
                        .blur(radius: 70)
                        .offset(x: geo.size.width * 0.6, y: geo.size.height * 0.2)

                    Circle()
                        .fill(DesignTokensV5.Colors.secondary.opacity(0.1))
                        .frame(width: 200, height: 200)
                        .blur(radius: 50)
                        .offset(x: -30, y: geo.size.height * 0.55)
                }
            }
            .ignoresSafeArea()
        }
    }
}

#Preview {
    MoneyFlowView()
}
