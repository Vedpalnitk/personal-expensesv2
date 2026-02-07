import SwiftUI

enum LGColor {
    private static let nightModeKey = "sparrow.native.nightModeEnabled"

    private static var isNightModeEnabled: Bool {
        UserDefaults.standard.bool(forKey: nightModeKey)
    }

    static var textPrimary: Color {
        isNightModeEnabled
            ? Color(red: 0.97, green: 0.98, blue: 1.0)   // web night --foreground
            : Color(red: 0.965, green: 0.984, blue: 1.0) // web dark --foreground
    }
    static var textSecondary: Color {
        isNightModeEnabled
            ? Color(red: 0.65, green: 0.70, blue: 1.0)   // web night --muted
            : Color(red: 0.71, green: 0.78, blue: 1.0)   // web dark --muted
    }
    static var textMuted: Color {
        isNightModeEnabled
            ? Color(red: 0.70, green: 0.75, blue: 0.90)  // web night --chart-text-muted
            : Color(red: 0.71, green: 0.78, blue: 1.0)   // web dark --muted
    }

    static var accent: Color { Color(red: 0.22, green: 0.74, blue: 0.97) }     // web --chart-primary
    static var accentAlt: Color { Color(red: 0.51, green: 0.55, blue: 0.97) }  // web --chart-indigo
    static var success: Color { Color(red: 0.29, green: 0.87, blue: 0.50) }    // web --chart-secondary
    static var warning: Color { Color(red: 0.98, green: 0.75, blue: 0.14) }    // web --chart-amber
    static var danger: Color { Color(red: 0.97, green: 0.44, blue: 0.44) }     // web --chart-accent

    static var bgStart: Color {
        isNightModeEnabled
            ? Color(red: 0.004, green: 0.008, blue: 0.027) // #010207
            : Color(red: 0.020, green: 0.106, blue: 0.239) // #051b3d
    }
    static var bgMid: Color {
        isNightModeEnabled
            ? Color(red: 0.051, green: 0.071, blue: 0.200) // #0d1233
            : Color(red: 0.137, green: 0.396, blue: 0.773) // #2365c5
    }
    static var bgEnd: Color {
        isNightModeEnabled
            ? Color(red: 0.082, green: 0.082, blue: 0.247) // #15153f
            : Color(red: 0.286, green: 0.867, blue: 1.0)   // #49ddff
    }

    static var glowCyan: Color { Color(red: 0.31, green: 0.82, blue: 1.0) }
    static var glowPink: Color { Color(red: 0.96, green: 0.45, blue: 0.71) }
    static var glowIndigo: Color { Color(red: 0.39, green: 0.40, blue: 0.95) }

    // Web glass tokens from globals.css (--card / --glass-border and glass utility classes)
    static var card: Color {
        isNightModeEnabled ? Color.white.opacity(0.08) : Color.white.opacity(0.15)
    }

    static var glassBorder: Color {
        isNightModeEnabled ? Color.white.opacity(0.22) : Color.white.opacity(0.35)
    }

    static var panelStroke: Color { Color.white.opacity(0.12) }      // .glass-panel border
    static var panelHighlightStroke: Color { Color.white.opacity(0.15) } // .glass-panel::before border
    static var panelGlossStart: Color { Color.white.opacity(0.12) }  // .glass-panel::before gradient start
    static var panelShimmer: Color { Color.white.opacity(0.08) }      // .glass-panel::after radial 1
    static var panelShimmerCyan: Color { Color(red: 0.306, green: 0.804, blue: 1.0).opacity(0.08) } // .glass-panel::after radial 2

    static var surface05: Color { Color.white.opacity(0.05) } // bg-white/5
    static var surface10: Color { Color.white.opacity(0.10) } // bg-white/10
    static var surface15: Color { Color.white.opacity(0.15) } // bg-white/15
    static var surface20: Color { Color.white.opacity(0.20) } // bg-white/20

    static var border10: Color { Color.white.opacity(0.10) } // border-white/10
    static var border20: Color { Color.white.opacity(0.20) } // border-white/20
    static var border30: Color { Color.white.opacity(0.30) } // border-white/30
}
