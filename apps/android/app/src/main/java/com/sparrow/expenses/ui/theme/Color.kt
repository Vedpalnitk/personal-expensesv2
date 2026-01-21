package com.sparrow.expenses.ui.theme

import androidx.compose.ui.graphics.Color

// Dark mode backgrounds
val DarkBackground1 = Color(0xFF0A0F1A)  // Black
val DarkBackground2 = Color(0xFF141A28)  // Dark navy
val DarkBackground3 = Color(0xFF1C2334)  // Graphite
val DarkBackground4 = Color(0xFF242C3F)  // Darker graphite

// Light mode backgrounds
val LightBackground1 = Color(0xFF0B1E4A)  // Deep blue
val LightBackground2 = Color(0xFF1B4FA8)  // Medium blue
val LightBackground3 = Color(0xFF2D7FE5)  // Blue
val LightBackground4 = Color(0xFF7BE7FF)  // Cyan

// Text colors
val ForegroundLight = Color(0xFFF7FBFF)   // Almost white
val ForegroundDark = Color(0xFFE8EEF8)    // Off-white
val MutedLight = Color(0xFFCDE6FF)        // Light cyan
val MutedDark = Color(0xFF9AA7BF)         // Gray

// Glass effect colors
val CardBackgroundDark = Color(0x1FFFFFFF)   // 12% white
val CardBackgroundLight = Color(0x2EFFFFFF)  // 18% white
val GlassBorderDark = Color(0x2EFFFFFF)      // 18% white
val GlassBorderLight = Color(0x66FFFFFF)     // 40% white

// Chart palette - Dark mode
val ChartSkyBlue = Color(0xFF7DD3FC)
val ChartCyan = Color(0xFF67E8F9)
val ChartPurple = Color(0xFFA78BFA)
val ChartPink = Color(0xFFF472B6)
val ChartAmber = Color(0xFFFBBF24)
val ChartBlue = Color(0xFF60A5FA)

// Chart palette - Light mode
val ChartSky = Color(0xFF38BDF8)
val ChartGreen = Color(0xFF34D399)
val ChartRed = Color(0xFFF87171)
val ChartPinkLight = Color(0xFFEC4899)
val ChartAmberLight = Color(0xFFFBBF24)
val ChartIndigo = Color(0xFF818CF8)

// Status colors
val StatusPositive = Color(0xFF34D399)   // Green
val StatusNegative = Color(0xFFF87171)   // Red
val StatusWarning = Color(0xFFFBBF24)    // Amber

// Accent colors
val AccentBlue = Color(0xFF3B82F6)
val AccentCyan = Color(0xFF06B6D4)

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
