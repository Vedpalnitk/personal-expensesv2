import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    VStack(spacing: 14) {
                        LGPanel(title: AppCopy.Settings.profileTitle, subtitle: AppCopy.Settings.profileSubtitle, variant: .graphite, titleWeight: .semibold) {
                            SettingsRow(label: "User", value: appState.currentUser?.email ?? "-")
                            SettingsRow(label: "Active folio", value: appState.activeFolioName ?? "Primary")
                        }

                        LGPanel(title: AppCopy.Settings.currencyTitle, subtitle: AppCopy.Settings.currencySubtitle, variant: .cobalt, titleWeight: .semibold) {
                            SettingsRow(label: "Primary", value: appState.currencyPreferences.baseCurrency)
                            SettingsRow(label: "Secondary", value: appState.currencyPreferences.displayCurrency ?? "None")
                        }

                        LGPanel(title: AppCopy.Settings.metadataTitle, subtitle: AppCopy.Settings.metadataSubtitle, variant: .aurora, titleWeight: .semibold) {
                            SettingsRow(label: "Accounts", value: "Manage")
                            SettingsRow(label: "Income categories", value: "Manage")
                            SettingsRow(label: "Expense categories", value: "Manage")
                        }

                        LGPanel(title: "Appearance", subtitle: "Match web platform theme modes", variant: .graphite, titleWeight: .semibold) {
                            Toggle(
                                "Night mode",
                                isOn: Binding(
                                    get: { appState.isNightModeEnabled },
                                    set: { appState.setNightModeEnabled($0) }
                                )
                            )
                            .foregroundStyle(LGColor.textPrimary)
                            .tint(LGColor.accent)

                            Text(appState.isNightModeEnabled ? "Using the web night gradient background." : "Using the web default gradient background.")
                                .font(LGTypography.meta)
                                .foregroundStyle(LGColor.textSecondary.opacity(0.86))
                        }

                        LGPanel(title: "Preview data", subtitle: "Populate charts when live ledger is empty", variant: .midnight, titleWeight: .semibold) {
                            Toggle(
                                "Use preview dataset",
                                isOn: Binding(
                                    get: { appState.isPreviewDataEnabled },
                                    set: { appState.setPreviewDataEnabled($0) }
                                )
                            )
                            .foregroundStyle(LGColor.textPrimary)
                            .tint(LGColor.accent)

                            Text("Loads a realistic ledger and account snapshot so Home, Ledger, and Insights can be reviewed before real data sync.")
                                .font(LGTypography.meta)
                                .foregroundStyle(LGColor.textSecondary.opacity(0.86))

                            Button {
                                appState.loadPreviewDataNow()
                            } label: {
                                Text("Load preview dataset now")
                                    .font(LGTypography.control)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(.white.opacity(0.12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(.white.opacity(0.18), lineWidth: 1)
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.white)

                            if appState.isInPreviewSession {
                                Button {
                                    appState.setPreviewDataEnabled(false)
                                    Task { await appState.logout() }
                                } label: {
                                    Text("Switch to account sign in")
                                        .font(LGTypography.control)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                }
                                .background(.white.opacity(0.08))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(.white.opacity(0.16), lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .buttonStyle(.plain)
                                .foregroundStyle(.white.opacity(0.88))
                            }
                        }

                        Button(role: .destructive) {
                            Task { await appState.logout() }
                        } label: {
                            Text("Log out")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(.white.opacity(0.1))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(.white.opacity(0.2), lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .foregroundStyle(.white)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Settings")
        }
    }
}

private struct SettingsRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(LGColor.textSecondary)
            Spacer()
            Text(value)
                .foregroundStyle(LGColor.textPrimary)
        }
        .font(LGTypography.control)
    }
}
