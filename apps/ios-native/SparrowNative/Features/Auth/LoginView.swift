import SwiftUI

struct LoginView: View {
    @Environment(AppState.self) private var appState

    @State private var email = "user@example.com"
    @State private var password = "123"

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView {
                    VStack(spacing: 18) {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles")
                                .foregroundStyle(LGColor.accent)
                            Text(AppCopy.Brand.appName)
                                .font(LGTypography.caption)
                                .tracking(1.5)
                                .foregroundStyle(LGColor.textSecondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(.white.opacity(0.12))
                        .overlay(Capsule().stroke(.white.opacity(0.2), lineWidth: 1))
                        .clipShape(Capsule())

                        Text(AppCopy.Brand.heroTitle)
                            .font(Font.system(size: 42, weight: .regular, design: .default))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(LGColor.textPrimary)

                        Text(AppCopy.Brand.heroSubtitle)
                            .font(LGTypography.body)
                            .foregroundStyle(LGColor.textSecondary.opacity(0.88))
                            .multilineTextAlignment(.center)

                        LGPanel(title: "Money pulse", subtitle: "One platform across web and iOS", variant: .aurora, titleWeight: .semibold) {
                            VStack(spacing: 9) {
                                FeatureRow(icon: "rectangle.3.group.bubble.left.fill", title: "Unified ledger", detail: "Track income, expenses, investments, transfers, and remittances in one timeline.")
                                FeatureRow(icon: "brain.head.profile", title: "Smart Insights", detail: "Surface trends and anomalies from your spending history.")
                                FeatureRow(icon: "arrow.left.arrow.right.square", title: "Moneyflow", detail: "Follow inflow, outflow, and net movement month by month.")
                            }
                        }

                        LGPanel(title: "Sign in", subtitle: "Access your Sparrow workspace", variant: .midnight, titleWeight: .semibold) {
                            TextField("Email", text: $email)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                                .autocorrectionDisabled(true)
                                .glassInputStyle()

                            SecureField("Password", text: $password)
                                .glassInputStyle()

                            if let authError = appState.authError {
                                Text(authError)
                                    .font(LGTypography.meta)
                                    .foregroundStyle(LGColor.warning)
                            }

                            Button {
                                Task { await appState.login(email: email, password: password) }
                            } label: {
                                HStack {
                                    if appState.isAuthenticating {
                                        ProgressView()
                                            .tint(.white)
                                    }
                                    Text(appState.isAuthenticating ? "Signing In..." : "Enter Sparrow")
                                        .font(LGTypography.control)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                            }
                            .disabled(appState.isAuthenticating || email.isEmpty || password.isEmpty)
                            .background(
                                LinearGradient(colors: [LGColor.accent, LGColor.accentAlt], startPoint: .leading, endPoint: .trailing)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(.white.opacity(0.35), lineWidth: 1)
                            )
                            .foregroundStyle(.white)

                            Button {
                                appState.enterPreviewMode()
                            } label: {
                                Text("Explore preview data")
                                    .font(LGTypography.control)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .background(.white.opacity(0.12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(.white.opacity(0.2), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(.white.opacity(0.92))
                        }
                    }
                    .padding(20)
                }
            }
            .navigationBarHidden(true)
        }
    }
}

private struct FeatureRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.white)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(LGTypography.body)
                    .foregroundStyle(LGColor.textPrimary)
                Text(detail)
                    .font(LGTypography.meta)
                    .foregroundStyle(LGColor.textSecondary.opacity(0.86))
            }
            Spacer()
        }
    }
}

private extension View {
    func glassInputStyle() -> some View {
        self
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(.white.opacity(0.15))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(.white.opacity(0.22), lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .foregroundStyle(.white)
    }
}
