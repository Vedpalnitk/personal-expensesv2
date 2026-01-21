//
//  QuickActionButton.swift
//  SparrowExpenses
//

import SwiftUI

struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            QuickActionCard(title: title, icon: icon, color: color)
        }
        .buttonStyle(.plain)
    }
}

struct QuickActionCard: View {
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(DesignTokensV6.Typography.title2)
                .fontWeight(.light)
                .foregroundStyle(color)

            Text(title)
                .font(DesignTokensV6.Typography.caption)
                .fontWeight(.light)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    HStack {
        QuickActionButton(title: "Add", icon: "plus", color: .blue) {}
        QuickActionCard(title: "Categories", icon: "folder.fill", color: .purple)
    }
    .padding()
}
