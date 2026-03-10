import SwiftUI

enum LGTypography {
    // The Expense Breakdown tile is the baseline for the app typography system.
    static let cardTitle = Font.system(size: 16, weight: .semibold, design: .default)
    static let body = Font.system(size: 14, weight: .regular, design: .default)
    static let meta = Font.system(size: 14, weight: .regular, design: .default)
    static let control = Font.system(size: 14, weight: .regular, design: .default)
    // Numeric values use SF Pro with monospaced digits applied at call sites.
    static let amount = Font.system(size: 18, weight: .regular, design: .default)
    static let amountCompact = Font.system(size: 14, weight: .semibold, design: .default)
    static let chip = Font.system(size: 11.5, weight: .semibold, design: .default)
    static let caption = Font.system(size: 11.5, weight: .semibold, design: .default)
}

enum LGPanelVariant {
    case graphite
    case aurora
    case midnight
    case cobalt
    case sunset
    case rose

    func gradient(isNightMode: Bool) -> LinearGradient {
        switch (self, isNightMode) {
        case (.graphite, false):
            return LinearGradient(
                colors: [
                    Color(red: 0.020, green: 0.047, blue: 0.118).opacity(0.95),
                    Color(red: 0.059, green: 0.153, blue: 0.306).opacity(0.75)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case (.graphite, true):
            return LinearGradient(
                colors: [
                    Color(red: 0.024, green: 0.039, blue: 0.094).opacity(0.98),
                    Color(red: 0.047, green: 0.094, blue: 0.180).opacity(0.82)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case (.aurora, false):
            return LinearGradient(
                colors: [
                    Color(red: 0.086, green: 0.306, blue: 0.388).opacity(0.85),
                    Color(red: 0.220, green: 0.741, blue: 0.973).opacity(0.55),
                    Color(red: 0.388, green: 0.400, blue: 0.945).opacity(0.65)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case (.aurora, true):
            return LinearGradient(
                colors: [
                    Color(red: 0.035, green: 0.176, blue: 0.220).opacity(0.88),
                    Color(red: 0.078, green: 0.349, blue: 0.529).opacity(0.62),
                    Color(red: 0.314, green: 0.267, blue: 0.706).opacity(0.58)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case (.midnight, false):
            return LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.322, blue: 0.659).opacity(0.95),
                    Color(red: 0.424, green: 0.388, blue: 1.0).opacity(0.85),
                    Color(red: 0.078, green: 0.722, blue: 0.651).opacity(0.75)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case (.midnight, true):
            return LinearGradient(
                colors: [
                    Color(red: 0.745, green: 0.243, blue: 0.541).opacity(0.92),
                    Color(red: 0.353, green: 0.314, blue: 0.804).opacity(0.78),
                    Color(red: 0.039, green: 0.549, blue: 0.549).opacity(0.68)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case (.cobalt, false):
            return LinearGradient(
                colors: [
                    Color(red: 0.059, green: 0.463, blue: 1.0).opacity(0.75),
                    Color(red: 0.231, green: 0.510, blue: 0.965).opacity(0.55),
                    Color(red: 0.055, green: 0.647, blue: 0.914).opacity(0.50)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case (.cobalt, true):
            return LinearGradient(
                colors: [
                    Color(red: 0.035, green: 0.275, blue: 0.627).opacity(0.78),
                    Color(red: 0.125, green: 0.392, blue: 0.824).opacity(0.58),
                    Color(red: 0.047, green: 0.471, blue: 0.784).opacity(0.50)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case (.sunset, false):
            return LinearGradient(
                colors: [
                    Color(red: 0.973, green: 0.443, blue: 0.443).opacity(0.80),
                    Color(red: 0.984, green: 0.573, blue: 0.235).opacity(0.70),
                    Color(red: 0.925, green: 0.282, blue: 0.600).opacity(0.65)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case (.sunset, true):
            return LinearGradient(
                colors: [
                    Color(red: 0.725, green: 0.314, blue: 0.353).opacity(0.78),
                    Color(red: 0.804, green: 0.412, blue: 0.216).opacity(0.70),
                    Color(red: 0.745, green: 0.275, blue: 0.490).opacity(0.65)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case (.rose, false):
            return LinearGradient(
                colors: [
                    Color(red: 0.957, green: 0.447, blue: 0.714).opacity(0.85),
                    Color(red: 0.925, green: 0.282, blue: 0.600).opacity(0.65),
                    Color(red: 0.506, green: 0.549, blue: 0.973).opacity(0.60)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case (.rose, true):
            return LinearGradient(
                colors: [
                    Color(red: 0.784, green: 0.353, blue: 0.588).opacity(0.85),
                    Color(red: 0.667, green: 0.255, blue: 0.549).opacity(0.68),
                    Color(red: 0.412, green: 0.471, blue: 0.882).opacity(0.62)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    func border(isNightMode: Bool) -> Color {
        switch (self, isNightMode) {
        case (.graphite, false): return Color(red: 0.616, green: 0.745, blue: 1.0).opacity(0.25)
        case (.graphite, true): return Color(red: 0.537, green: 0.627, blue: 0.922).opacity(0.20)
        case (.aurora, false): return Color(red: 0.729, green: 0.902, blue: 0.992).opacity(0.40)
        case (.aurora, true): return Color(red: 0.580, green: 0.824, blue: 1.0).opacity(0.32)
        case (.midnight, false): return Color(red: 0.957, green: 0.733, blue: 1.0).opacity(0.60)
        case (.midnight, true): return Color(red: 0.859, green: 0.667, blue: 1.0).opacity(0.45)
        case (.cobalt, false): return Color(red: 0.749, green: 0.859, blue: 0.996).opacity(0.35)
        case (.cobalt, true): return Color(red: 0.608, green: 0.769, blue: 1.0).opacity(0.30)
        case (.sunset, false): return Color(red: 0.996, green: 0.843, blue: 0.667).opacity(0.50)
        case (.sunset, true): return Color(red: 1.0, green: 0.725, blue: 0.608).opacity(0.40)
        case (.rose, false): return Color(red: 0.984, green: 0.812, blue: 0.910).opacity(0.50)
        case (.rose, true): return Color(red: 0.922, green: 0.765, blue: 0.863).opacity(0.40)
        }
    }

    func shadow(isNightMode: Bool) -> Color {
        switch (self, isNightMode) {
        case (.graphite, false): return Color(red: 0.008, green: 0.035, blue: 0.110).opacity(0.60)
        case (.graphite, true): return Color(red: 0.0, green: 0.016, blue: 0.055).opacity(0.75)
        case (.aurora, false): return Color(red: 0.055, green: 0.647, blue: 0.914).opacity(0.35)
        case (.aurora, true): return Color(red: 0.047, green: 0.314, blue: 0.549).opacity(0.45)
        case (.midnight, false): return Color(red: 0.212, green: 0.075, blue: 0.329).opacity(0.70)
        case (.midnight, true): return Color(red: 0.212, green: 0.075, blue: 0.329).opacity(0.75)
        case (.cobalt, false): return Color(red: 0.031, green: 0.184, blue: 0.286).opacity(0.50)
        case (.cobalt, true): return Color(red: 0.020, green: 0.094, blue: 0.235).opacity(0.65)
        case (.sunset, false): return Color(red: 0.600, green: 0.106, blue: 0.106).opacity(0.45)
        case (.sunset, true): return Color(red: 0.361, green: 0.078, blue: 0.078).opacity(0.60)
        case (.rose, false): return Color(red: 0.514, green: 0.094, blue: 0.263).opacity(0.40)
        case (.rose, true): return Color(red: 0.275, green: 0.059, blue: 0.157).opacity(0.60)
        }
    }
}

struct LGPageBackground: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if appState.isNightModeEnabled {
                    nightBackground(size: geometry.size)
                } else {
                    defaultBackground(size: geometry.size)
                }
            }
            .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private func defaultBackground(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.196, green: 0.286, blue: 0.643),
                    Color(red: 0.231, green: 0.467, blue: 0.890),
                    Color(red: 0.302, green: 0.655, blue: 0.957),
                    Color(red: 0.600, green: 0.900, blue: 1.0)
                ],
                startPoint: UnitPoint(x: 0.16, y: 0.0),
                endPoint: UnitPoint(x: 0.90, y: 1.0)
            )

            Group {
                RadialGradient(
                    colors: [Color.white.opacity(0.52), .clear],
                    center: UnitPoint(x: 0.26, y: 0.18),
                    startRadius: 0,
                    endRadius: size.width * 0.52
                )
                RadialGradient(
                    colors: [Color(red: 1.0, green: 0.871, blue: 0.620).opacity(0.30), .clear],
                    center: UnitPoint(x: 0.88, y: 0.02),
                    startRadius: 0,
                    endRadius: size.width * 0.42
                )
                RadialGradient(
                    colors: [Color(red: 0.580, green: 0.902, blue: 1.0).opacity(0.42), .clear],
                    center: UnitPoint(x: 0.08, y: 0.86),
                    startRadius: 0,
                    endRadius: size.width * 0.44
                )
                RadialGradient(
                    colors: [Color(red: 0.447, green: 0.584, blue: 1.0).opacity(0.30), .clear],
                    center: UnitPoint(x: 0.76, y: 0.54),
                    startRadius: 0,
                    endRadius: size.width * 0.62
                )
            }
            .blendMode(.screen)
            .opacity(0.96)
        }
    }

    @ViewBuilder
    private func nightBackground(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.004, green: 0.008, blue: 0.027), // #010207
                    Color(red: 0.027, green: 0.051, blue: 0.114), // #070d1d
                    Color(red: 0.051, green: 0.071, blue: 0.200), // #0d1233
                    Color(red: 0.082, green: 0.082, blue: 0.247)  // #15153f
                ],
                startPoint: UnitPoint(x: 0.10, y: 0.0),
                endPoint: UnitPoint(x: 0.92, y: 1.0)
            )

            RadialGradient(
                colors: [Color(red: 0.133, green: 0.827, blue: 0.933).opacity(0.10), .clear],
                center: UnitPoint(x: 0.15, y: 0.15),
                startRadius: 0,
                endRadius: size.width * 2.6
            )
            RadialGradient(
                colors: [Color(red: 0.851, green: 0.275, blue: 0.937).opacity(0.10), .clear],
                center: UnitPoint(x: 0.80, y: 0.0),
                startRadius: 0,
                endRadius: size.width * 2.2
            )
            RadialGradient(
                colors: [Color(red: 0.388, green: 0.400, blue: 0.945).opacity(0.08), .clear],
                center: UnitPoint(x: 0.75, y: 0.80),
                startRadius: 0,
                endRadius: size.width * 2.2
            )

            Group {
                RadialGradient(
                    colors: [Color(red: 0.314, green: 0.824, blue: 1.0).opacity(0.35), .clear],
                    center: UnitPoint(x: 0.22, y: 0.16),
                    startRadius: 0,
                    endRadius: size.width * 0.44
                )
                RadialGradient(
                    colors: [Color(red: 0.957, green: 0.447, blue: 0.714).opacity(0.25), .clear],
                    center: UnitPoint(x: 0.78, y: 0.08),
                    startRadius: 0,
                    endRadius: size.width * 0.45
                )
                RadialGradient(
                    colors: [Color(red: 0.388, green: 0.400, blue: 0.945).opacity(0.32), .clear],
                    center: UnitPoint(x: 0.14, y: 0.78),
                    startRadius: 0,
                    endRadius: size.width * 0.40
                )
            }
            .blendMode(.screen)
            .opacity(0.70)
        }
    }
}

struct LGPanel<Content: View>: View {
    @Environment(AppState.self) private var appState

    let title: String?
    let subtitle: String?
    let variant: LGPanelVariant
    let titleWeight: Font.Weight
    @ViewBuilder let content: Content

    init(
        title: String? = nil,
        subtitle: String? = nil,
        variant: LGPanelVariant = .graphite,
        titleWeight: Font.Weight = .semibold,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.variant = variant
        self.titleWeight = titleWeight
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title, !title.isEmpty || (subtitle?.isEmpty == false) {
                VStack(alignment: .leading, spacing: 4) {
                    if !title.isEmpty {
                        Text(title)
                            .font(LGTypography.cardTitle.weight(titleWeight))
                            .foregroundStyle(LGColor.textPrimary)
                    }
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(LGTypography.meta)
                            .foregroundStyle(.white.opacity(0.88))
                    }
                }
            }

            content
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(variant.gradient(isNightMode: appState.isNightModeEnabled))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(LGColor.panelStroke, lineWidth: 1)
                .allowsHitTesting(false)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(LGColor.panelHighlightStroke, lineWidth: 1)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(
                            LinearGradient(
                                stops: [
                                    .init(color: LGColor.panelGlossStart, location: 0.0),
                                    .init(color: .clear, location: 0.55),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .blendMode(.screen)
                .opacity(0.65)
                .allowsHitTesting(false)
        }
        .overlay {
            GeometryReader { proxy in
                let width = proxy.size.width

                ZStack {
                    RadialGradient(
                        colors: [LGColor.panelShimmer, .clear],
                        center: UnitPoint(x: 0.20, y: 0.20),
                        startRadius: 0,
                        endRadius: width * 0.45
                    )
                    RadialGradient(
                        colors: [LGColor.panelShimmerCyan, .clear],
                        center: UnitPoint(x: 0.80, y: 0.0),
                        startRadius: 0,
                        endRadius: width * 0.40
                    )
                }
                .opacity(0.8)
                .blendMode(.screen)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: variant.shadow(isNightMode: appState.isNightModeEnabled), radius: 26, x: 0, y: 12)
    }
}

struct LGPill: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(LGTypography.caption)
            .tracking(1.3)
            .foregroundStyle(LGColor.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(LGColor.surface10)
            .overlay(
                Capsule().stroke(LGColor.border20, lineWidth: 1)
            )
            .clipShape(Capsule())
    }
}

extension View {
    func lgSegmentedShell() -> some View {
        self
            .padding(3)
            .background(Color.white.opacity(0.08))
            .overlay(
                Capsule()
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            )
            .clipShape(Capsule())
    }

    func lgSegmentedItemStyle(active: Bool, accent: Color = LGColor.accent) -> some View {
        self
            .font(LGTypography.control)
            .foregroundStyle(active ? LGColor.textPrimary : .white.opacity(0.68))
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(active ? Color.white.opacity(0.16) : Color.clear)
            .overlay(
                Capsule()
                    .stroke(active ? accent.opacity(0.34) : Color.clear, lineWidth: 1)
            )
            .clipShape(Capsule())
    }
}

struct LGStatTile: View {
    let label: String
    let value: String
    let delta: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(LGTypography.caption)
                .foregroundStyle(LGColor.textSecondary.opacity(0.88))
            Text(value)
                .font(LGTypography.amount)
                .foregroundStyle(LGColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if let delta {
                Text(delta)
                    .font(LGTypography.caption)
                    .foregroundStyle(LGColor.success)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(LGColor.surface05)
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .stroke(LGColor.border10, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }
}

struct LGFloatingActionButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(LGTypography.amount)
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [LGColor.accent, LGColor.accentAlt],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .overlay(
                    Circle()
                        .stroke(.white.opacity(0.45), lineWidth: 1)
                )
        }
        .shadow(color: LGColor.accent.opacity(0.58), radius: 18, x: 0, y: 10)
        .shadow(color: LGColor.accentAlt.opacity(0.40), radius: 30, x: 0, y: 14)
        .accessibilityLabel("Quick add")
    }
}

struct LGToolbarAppIcon: View {
    var body: some View {
        LGGlassToolbarOrb(accentColor: LGColor.accent) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.22),
                                LGColor.accent.opacity(0.22)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 28, height: 28)

                Image(systemName: "bird.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.97))
            }
        }
        .accessibilityLabel("App icon")
    }
}

struct LGToolbarAvatar: View {
    var body: some View {
        LGGlassToolbarOrb(accentColor: LGColor.accentAlt) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: 28, height: 28)

                Image(systemName: "person.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.95))
                    .offset(y: 1)
            }
        }
        .accessibilityLabel("Account avatar")
    }
}

private struct LGGlassToolbarOrb<Content: View>: View {
    let accentColor: Color
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            Circle()
                .stroke(accentColor.opacity(0.24), lineWidth: 1)
                .frame(width: 52, height: 52)

            Circle()
                .fill(accentColor.opacity(0.10))
                .frame(width: 46, height: 46)

            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.28),
                            Color.white.opacity(0.10)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 42, height: 42)
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.34), lineWidth: 1)
                )
                .overlay(
                    Circle()
                        .stroke(accentColor.opacity(0.32), lineWidth: 1)
                        .padding(2)
                )
                .background(
                    Circle()
                        .fill(accentColor.opacity(0.18))
                        .blur(radius: 10)
                )

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.24),
                            .clear
                        ],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: 18
                    )
                )
                .frame(width: 36, height: 36)
                .offset(x: -5, y: -6)

            content
        }
        .frame(width: 52, height: 52)
        .shadow(color: accentColor.opacity(0.18), radius: 12, x: 0, y: 6)
    }
}
