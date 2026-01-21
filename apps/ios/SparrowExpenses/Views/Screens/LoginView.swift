//
//  LoginView.swift
//  SparrowExpenses
//
//  Login screen for authentication
//

import SwiftUI
import Combine

struct LoginView: View {
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.colorScheme) var colorScheme

    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showPassword = false

    private var isDarkMode: Bool { colorScheme == .dark }
    private var accentCyan: Color { DesignTokensV6.Accent.primary(isDarkMode) }

    var body: some View {
        ZStack {
            V6Background(isDarkMode: isDarkMode)

            ScrollView {
                VStack(spacing: 32) {
                    Spacer()
                        .frame(height: 60)

                    // Logo and title
                    VStack(spacing: 16) {
                        Image(systemName: "dollarsign.circle.fill")
                            .font(DesignTokensV6.Typography.custom(size: 80, weight: .regular))
                            .foregroundStyle(accentCyan)

                        Text("Sparrow")
                            .font(DesignTokensV6.Typography.displayLarge)
                            .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))

                        Text("Track your expenses with ease")
                            .font(DesignTokensV6.Typography.body)
                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                    }

                    Spacer()
                        .frame(height: 20)

                    // Login form
                    GlassPanelV6(isDarkMode: isDarkMode, variant: .graphite) {
                        VStack(spacing: 20) {
                            // Email field
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Email")
                                    .font(DesignTokensV6.Typography.label)
                                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                                TextField("", text: $email)
                                    .textFieldStyle(.plain)
                                    .keyboardType(.emailAddress)
                                    .textContentType(.emailAddress)
                                    .autocapitalization(.none)
                                    .font(DesignTokensV6.Typography.body)
                                    .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                                    .padding()
                                    .background(DesignTokensV6.Colors.cardBackground(isDarkMode))
                                    .clipShape(RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md)
                                            .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                                    )
                            }

                            // Password field
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Password")
                                    .font(DesignTokensV6.Typography.label)
                                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                                HStack {
                                    if showPassword {
                                        TextField("", text: $password)
                                            .textFieldStyle(.plain)
                                            .textContentType(.password)
                                    } else {
                                        SecureField("", text: $password)
                                            .textFieldStyle(.plain)
                                            .textContentType(.password)
                                    }

                                    Button {
                                        showPassword.toggle()
                                    } label: {
                                        Image(systemName: showPassword ? "eye.slash" : "eye")
                                            .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))
                                    }
                                }
                                .font(DesignTokensV6.Typography.body)
                                .foregroundStyle(DesignTokensV6.Colors.foreground(isDarkMode))
                                .padding()
                                .background(DesignTokensV6.Colors.cardBackground(isDarkMode))
                                .clipShape(RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md))
                                .overlay(
                                    RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md)
                                        .stroke(DesignTokensV6.Colors.glassBorder(isDarkMode), lineWidth: 1)
                                )
                            }

                            // Error message
                            if let errorMessage = errorMessage {
                                Text(errorMessage)
                                    .font(DesignTokensV6.Typography.bodySmall)
                                    .foregroundStyle(DesignTokensV6.Status.negative)
                                    .multilineTextAlignment(.center)
                            }

                            // Demo credentials hint
                            VStack(spacing: 8) {
                                Text("Demo Credentials")
                                    .font(DesignTokensV6.Typography.label)
                                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode))

                                HStack(spacing: 16) {
                                    Button {
                                        email = "user@example.com"
                                        password = "123"
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "person.fill")
                                                .font(DesignTokensV6.Typography.custom(size: 12, weight: .regular))
                                            Text("user@example.com")
                                                .font(DesignTokensV6.Typography.bodySmall)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(DesignTokensV6.Colors.cardBackground(isDarkMode))
                                        .foregroundStyle(accentCyan)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(accentCyan.opacity(0.3), lineWidth: 1)
                                        )
                                    }
                                }

                                Text("Tap to auto-fill")
                                    .font(DesignTokensV6.Typography.label)
                                    .foregroundStyle(DesignTokensV6.Colors.muted(isDarkMode).opacity(0.7))
                            }
                            .padding(.vertical, 8)

                            // Login button
                            Button {
                                Task { await login() }
                            } label: {
                                HStack {
                                    if isLoading {
                                        ProgressView()
                                            .tint(.white)
                                    } else {
                                        Text("Sign In")
                                            .font(DesignTokensV6.Typography.body)
                                            .fontWeight(.light)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(accentCyan)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: DesignTokensV6.Radius.md))
                            }
                            .disabled(isLoading || email.isEmpty || password.isEmpty)
                            .opacity(email.isEmpty || password.isEmpty ? 0.6 : 1)
                        }
                    }
                    .padding(.horizontal, 24)

                    Spacer()
                }
            }
        }
    }

    private func login() async {
        isLoading = true
        errorMessage = nil

        do {
            _ = try await AuthService.shared.login(email: email, password: password)
            // AuthService.login already updates AuthManager
        } catch let error as APIError {
            switch error {
            case .unauthorized:
                errorMessage = "Invalid email or password"
            case .serverError(let message):
                errorMessage = message
            default:
                errorMessage = "Login failed. Please try again."
            }
        } catch {
            errorMessage = "Unable to connect. Please check your connection."
        }

        isLoading = false
    }
}

#Preview {
    LoginView()
        .environmentObject(AuthManager.shared)
}
