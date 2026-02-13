import SwiftUI

struct QuickActionSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                VStack(spacing: 12) {
                    LGPanel(title: "Quick actions", subtitle: "Create entries from anywhere", variant: .aurora, titleWeight: .semibold) {
                        ForEach(QuickActionType.allCases) { action in
                            Button {
                                appState.selectQuickAction(action)
                                dismiss()
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: action.systemImage)
                                        .foregroundStyle(.white)
                                        .font(LGTypography.amount)
                                        .frame(width: 28)
                                    Text(action.rawValue)
                                        .foregroundStyle(.white)
                                        .font(LGTypography.cardTitle)
                                    Spacer()
                                    Image(systemName: "arrow.up.forward")
                                        .font(LGTypography.caption)
                                        .foregroundStyle(.white.opacity(0.8))
                                }
                                .padding(14)
                                .background(.white.opacity(0.12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(.white.opacity(0.2), lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
