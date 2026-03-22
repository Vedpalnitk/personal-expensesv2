package com.sparrow.expenses.ui.theme

import androidx.compose.ui.graphics.Color

// Editorial light canvas
val DarkBackground1 = Color(0xFFF4F1EA)
val DarkBackground2 = Color(0xFFEDE6DA)
val DarkBackground3 = Color(0xFFE2D5C3)
val DarkBackground4 = Color(0xFFD5C0A1)

// Optional light canvas tokens
val LightBackground1 = Color(0xFFFFFDF7)
val LightBackground2 = Color(0xFFF7F1E7)
val LightBackground3 = Color(0xFFEDE4D6)
val LightBackground4 = Color(0xFFE3D7C7)

// Foreground tokens
val ForegroundLight = Color(0xFF1E1A14)
val ForegroundDark = Color(0xFF3A3228)
val MutedLight = Color(0xFF766B5D)
val MutedDark = Color(0xFF6B6256)
val OnAccent = Color(0xFFFFF8F3)

// Glass and depth tokens
val CardBackgroundDark = Color(0xFFFDF9F1)
val CardBackgroundLight = Color(0xFFF7F0E4)
val CardBackgroundEmphasis = Color(0xFFFFE2C9)
val GlassBorderDark = Color(0x33261E14)
val GlassBorderLight = Color(0x52261E14)
val OverlaySoft = Color(0x12261E14)
val OverlayStrong = Color(0x1F261E14)

// Chart palette - dark
val ChartSkyBlue = Color(0xFFD4603A)
val ChartCyan = Color(0xFF2B8B78)
val ChartPurple = Color(0xFF7C6CCF)
val ChartPink = Color(0xFFB34E6F)
val ChartAmber = Color(0xFFC08A1A)
val ChartBlue = Color(0xFF5077B8)

// Chart palette - light
val ChartSky = Color(0xFFB94E2D)
val ChartGreen = Color(0xFF1F8D4C)
val ChartRed = Color(0xFFC64545)
val ChartPinkLight = Color(0xFF9E3F67)
val ChartAmberLight = Color(0xFFA57312)
val ChartIndigo = Color(0xFF6150B6)

// Status tokens
val StatusPositive = Color(0xFF1F8D4C)
val StatusNegative = Color(0xFFC64545)
val StatusWarning = Color(0xFFC08A1A)

// Accent tokens
val AccentBlue = Color(0xFFD4603A)
val AccentCyan = Color(0xFF2A8A78)
val AccentIndigo = Color(0xFF7A6FD1)

object SparrowColors {
    val chartPaletteDark = listOf(
        ChartSkyBlue,
        ChartCyan,
        ChartPurple,
        ChartPink,
        ChartAmber,
        ChartBlue
    )

    val chartPaletteLight = listOf(
        ChartSky,
        ChartGreen,
        ChartRed,
        ChartPinkLight,
        ChartAmberLight,
        ChartIndigo
    )

    fun chartColor(index: Int, isDark: Boolean = true): Color {
        val palette = if (isDark) chartPaletteDark else chartPaletteLight
        return palette[index % palette.size]
    }
}
