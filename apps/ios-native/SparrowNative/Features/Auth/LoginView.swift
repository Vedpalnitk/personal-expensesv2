import SwiftUI

struct LoginView: View {
    @Environment(AppState.self) private var appState

    @State private var email = "user@example.com"
    @State private var password = "123"
    @State private var selectedStoryPage = 0

    private let storyPages: [LandingStoryPage] = [
        .init(
            eyebrow: "MONEY PULSE",
            title: "Clarity at a glance",
            detail: "Track movement, not noise. Sparrow keeps the signal visible across web and iOS.",
            variant: .graphite,
            visual: .pulse
        ),
        .init(
            eyebrow: "UNIFIED LEDGER",
            title: "One timeline for every money event",
            detail: "Income, expenses, investments, transfers, and remittances stay structured in one place.",
            variant: .cobalt,
            visual: .ledger
        ),
        .init(
            eyebrow: "MULTI-CURRENCY",
            title: "Primary and secondary views stay aligned",
            detail: "Monitor balances and reporting across currencies without splitting the workspace.",
            variant: .aurora,
            visual: .currency
        ),
        .init(
            eyebrow: "GOAL-FOCUSED",
            title: "From transaction capture to intent",
            detail: "Budgets, goals, and insights stay connected to the ledger instead of living in separate tools.",
            variant: .rose,
            visual: .goals
        ),
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                LGPageBackground()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        heroBlock
                        storyCarousel
                        signInPanel
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 22)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .navigationBarHidden(true)
        }
    }

    private var heroBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .semibold, design: .default))
                    .foregroundStyle(LGColor.accent)

                Text(AppCopy.Brand.appName)
                    .font(LGTypography.caption)
                    .tracking(3.2)
                    .foregroundStyle(LGColor.textPrimary.opacity(0.94))
                    .lineLimit(1)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.white.opacity(0.10))
            .overlay(
                Capsule(style: .continuous)
                    .stroke(.white.opacity(0.16), lineWidth: 1)
            )
            .clipShape(Capsule(style: .continuous))

            VStack(alignment: .leading, spacing: 10) {
                Text(AppCopy.Brand.heroTitle)
                    .font(.system(size: 36, weight: .regular, design: .default))
                    .foregroundStyle(LGColor.textPrimary)
                    .lineSpacing(2)

                Text(AppCopy.Brand.heroSubtitle)
                    .font(LGTypography.meta)
                    .foregroundStyle(.white.opacity(0.80))
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                LandingPill(text: "Import-first")
                LandingPill(text: "Private")
                LandingPill(text: "Cross-platform")
            }
        }
    }

    private var storyCarousel: some View {
        VStack(alignment: .leading, spacing: 12) {
            TabView(selection: $selectedStoryPage) {
                ForEach(Array(storyPages.enumerated()), id: \.offset) { index, page in
                    LandingStoryCard(page: page)
                        .tag(index)
                        .padding(.trailing, 6)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 308)

            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    ForEach(storyPages.indices, id: \.self) { index in
                        Capsule(style: .continuous)
                            .fill(index == selectedStoryPage ? Color.white.opacity(0.90) : Color.white.opacity(0.22))
                            .frame(width: index == selectedStoryPage ? 22 : 8, height: 8)
                    }
                }

                Spacer(minLength: 8)

                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                        selectedStoryPage = (selectedStoryPage + 1) % storyPages.count
                    }
                } label: {
                    HStack(spacing: 8) {
                        Text("Next")
                            .font(LGTypography.chip)
                            .tracking(1.8)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 12, weight: .semibold, design: .default))
                    }
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.08))
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(.white.opacity(0.16), lineWidth: 1)
                    )
                    .clipShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var signInPanel: some View {
        LGPanel(title: "Sign in", subtitle: "Access your Sparrow workspace", variant: .midnight, titleWeight: .semibold) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    inputLabel("Email")
                    TextField("you@domain.com", text: $email)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .autocorrectionDisabled(true)
                        .landingInputStyle()
                }

                VStack(alignment: .leading, spacing: 6) {
                    inputLabel("Password")
                    SecureField("••••••••", text: $password)
                        .landingInputStyle()
                }

                if let authError = appState.authError {
                    Text(authError)
                        .font(LGTypography.meta)
                        .foregroundStyle(LGColor.warning)
                }

                Button {
                    Task { await appState.login(email: email, password: password) }
                } label: {
                    HStack(spacing: 8) {
                        if appState.isAuthenticating {
                            ProgressView()
                                .tint(.white)
                        }

                        Text(appState.isAuthenticating ? "Working…" : "Enter Sparrow")
                            .font(LGTypography.control.weight(.semibold))

                        if !appState.isAuthenticating {
                            Image(systemName: "arrow.right")
                                .font(.system(size: 13, weight: .semibold, design: .default))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .disabled(appState.isAuthenticating || email.isEmpty || password.isEmpty)
                .background(
                    LinearGradient(
                        colors: [LGColor.accent, LGColor.accentAlt],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(.white.opacity(0.30), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .foregroundStyle(.white)

                HStack {
                    Button {
                        appState.enterPreviewMode()
                    } label: {
                        Text("Explore preview data")
                            .font(LGTypography.control)
                            .foregroundStyle(.white.opacity(0.88))
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 8)

                    Text("Encrypted session")
                        .font(LGTypography.caption)
                        .tracking(2.0)
                        .foregroundStyle(.white.opacity(0.64))
                }
            }
        }
    }

    private func inputLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(LGTypography.caption)
            .tracking(3.0)
            .foregroundStyle(.white.opacity(0.74))
    }
}

private struct LandingStoryPage {
    let eyebrow: String
    let title: String
    let detail: String
    let variant: LGPanelVariant
    let visual: LandingVisualKind
}

private enum LandingVisualKind {
    case pulse
    case ledger
    case currency
    case goals
}

private struct LandingStoryCard: View {
    let page: LandingStoryPage

    var body: some View {
        LGPanel(variant: page.variant, titleWeight: .semibold) {
            VStack(alignment: .leading, spacing: 14) {
                Text(page.eyebrow)
                    .font(LGTypography.caption)
                    .tracking(3.2)
                    .foregroundStyle(LGColor.textPrimary.opacity(0.82))

                VStack(alignment: .leading, spacing: 6) {
                    Text(page.title)
                        .font(.system(size: 24, weight: .regular, design: .default))
                        .foregroundStyle(LGColor.textPrimary)

                    Text(page.detail)
                        .font(LGTypography.meta)
                        .foregroundStyle(.white.opacity(0.80))
                        .fixedSize(horizontal: false, vertical: true)
                }

                landingVisual
                    .frame(maxWidth: .infinity)
                    .frame(height: 164)
            }
        }
    }

    @ViewBuilder
    private var landingVisual: some View {
        switch page.visual {
        case .pulse:
            LandingPulseVisual()
        case .ledger:
            LandingLedgerVisual()
        case .currency:
            LandingCurrencyVisual()
        case .goals:
            LandingGoalsVisual()
        }
    }
}

private struct LandingPulseVisual: View {
    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height

            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.black.opacity(0.22))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(.white.opacity(0.10), lineWidth: 1)
                    )

                Path { path in
                    path.move(to: CGPoint(x: width * 0.08, y: height * 0.70))
                    path.addCurve(
                        to: CGPoint(x: width * 0.30, y: height * 0.35),
                        control1: CGPoint(x: width * 0.14, y: height * 0.32),
                        control2: CGPoint(x: width * 0.22, y: height * 0.26)
                    )
                    path.addCurve(
                        to: CGPoint(x: width * 0.55, y: height * 0.46),
                        control1: CGPoint(x: width * 0.39, y: height * 0.54),
                        control2: CGPoint(x: width * 0.47, y: height * 0.58)
                    )
                    path.addCurve(
                        to: CGPoint(x: width * 0.80, y: height * 0.28),
                        control1: CGPoint(x: width * 0.64, y: height * 0.18),
                        control2: CGPoint(x: width * 0.72, y: height * 0.16)
                    )
                    path.addLine(to: CGPoint(x: width * 0.80, y: height * 0.98))
                    path.addLine(to: CGPoint(x: width * 0.08, y: height * 0.98))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [LGColor.accent.opacity(0.24), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                Path { path in
                    path.move(to: CGPoint(x: width * 0.08, y: height * 0.70))
                    path.addCurve(
                        to: CGPoint(x: width * 0.30, y: height * 0.35),
                        control1: CGPoint(x: width * 0.14, y: height * 0.32),
                        control2: CGPoint(x: width * 0.22, y: height * 0.26)
                    )
                    path.addCurve(
                        to: CGPoint(x: width * 0.55, y: height * 0.46),
                        control1: CGPoint(x: width * 0.39, y: height * 0.54),
                        control2: CGPoint(x: width * 0.47, y: height * 0.58)
                    )
                    path.addCurve(
                        to: CGPoint(x: width * 0.80, y: height * 0.28),
                        control1: CGPoint(x: width * 0.64, y: height * 0.18),
                        control2: CGPoint(x: width * 0.72, y: height * 0.16)
                    )
                }
                .stroke(
                    LinearGradient(
                        colors: [
                            Color(red: 0.957, green: 0.447, blue: 0.714),
                            Color(red: 0.659, green: 0.333, blue: 0.969),
                            LGColor.accent
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
                )
                .shadow(color: LGColor.accent.opacity(0.28), radius: 10, x: 0, y: 0)

                HStack {
                    Text("WEEK 1")
                    Spacer()
                    Text("WEEK 4")
                }
                .font(LGTypography.caption)
                .tracking(2.0)
                .foregroundStyle(.white.opacity(0.64))
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
    }
}

private struct LandingLedgerVisual: View {
    var body: some View {
        VStack(spacing: 10) {
            LandingLedgerRow(kind: "INCOME", title: "Salary", value: "+$4,200", tone: LGColor.success)
            LandingLedgerRow(kind: "EXPENSE", title: "Travel", value: "-$980", tone: LGColor.danger)
            LandingLedgerRow(kind: "TRANSFER", title: "Savings move", value: "$600", tone: LGColor.accent)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.20))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.white.opacity(0.10), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct LandingLedgerRow: View {
    let kind: String
    let title: String
    let value: String
    let tone: Color

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(tone.opacity(0.22))
                .frame(width: 12, height: 12)

            VStack(alignment: .leading, spacing: 2) {
                Text(kind)
                    .font(LGTypography.caption)
                    .tracking(2.4)
                    .foregroundStyle(.white.opacity(0.62))
                Text(title)
                    .font(LGTypography.control)
                    .foregroundStyle(LGColor.textPrimary)
            }

            Spacer(minLength: 8)

            Text(value)
                .font(LGTypography.control.weight(.semibold))
                .foregroundStyle(LGColor.textPrimary)
                .monospacedDigit()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct LandingCurrencyVisual: View {
    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                LandingCurrencyTile(code: "USD", amount: "$83,470", detail: "Primary")
                LandingCurrencyTile(code: "INR", amount: "Rs69.2L", detail: "Secondary")
            }

            HStack(spacing: 10) {
                LandingPill(text: "Net worth")
                LandingPill(text: "Cash")
                LandingPill(text: "Liabilities")
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.20))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.white.opacity(0.10), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct LandingCurrencyTile: View {
    let code: String
    let amount: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(code)
                .font(LGTypography.caption)
                .tracking(2.8)
                .foregroundStyle(.white.opacity(0.70))
            Text(amount)
                .font(LGTypography.amountCompact)
                .foregroundStyle(LGColor.textPrimary)
                .monospacedDigit()
            Text(detail)
                .font(LGTypography.caption)
                .tracking(1.8)
                .foregroundStyle(LGColor.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct LandingGoalsVisual: View {
    var body: some View {
        VStack(spacing: 12) {
            LandingGoalRow(title: "Emergency fund", progress: 0.76, detail: "76% funded")
            LandingGoalRow(title: "Travel reserve", progress: 0.42, detail: "Next milestone in April")
            LandingGoalRow(title: "Investments", progress: 0.58, detail: "58% of plan")
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.20))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.white.opacity(0.10), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct LandingGoalRow: View {
    let title: String
    let progress: Double
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(title)
                    .font(LGTypography.control)
                    .foregroundStyle(LGColor.textPrimary)
                Spacer(minLength: 8)
                Text(detail)
                    .font(LGTypography.caption)
                    .tracking(1.6)
                    .foregroundStyle(.white.opacity(0.70))
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.08))
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [LGColor.accent, LGColor.accentAlt],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(proxy.size.width * progress, 18))
                }
            }
            .frame(height: 8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct LandingPill: View {
    let text: String

    var body: some View {
        Text(text)
            .font(LGTypography.caption)
            .tracking(1.5)
            .foregroundStyle(.white.opacity(0.84))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.white.opacity(0.08))
            .overlay(
                Capsule(style: .continuous)
                    .stroke(.white.opacity(0.14), lineWidth: 1)
            )
            .clipShape(Capsule(style: .continuous))
    }
}

private extension View {
    func landingInputStyle() -> some View {
        self
            .font(LGTypography.control)
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(.white.opacity(0.12))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(.white.opacity(0.18), lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .foregroundStyle(.white)
    }
}

#Preview("Login") {
    LoginView()
        .environment(AppState.makePreviewState())
}
