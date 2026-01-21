package com.sparrow.expenses.ui.theme

import android.app.Activity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat

private val DarkColorScheme = darkColorScheme(
    primary = AccentBlue,
    onPrimary = ForegroundLight,
    primaryContainer = DarkBackground3,
    onPrimaryContainer = ForegroundLight,
    secondary = AccentCyan,
    onSecondary = ForegroundLight,
    secondaryContainer = DarkBackground4,
    onSecondaryContainer = ForegroundLight,
    tertiary = ChartPurple,
    onTertiary = ForegroundLight,
    background = DarkBackground1,
    onBackground = ForegroundLight,
    surface = DarkBackground2,
    onSurface = ForegroundLight,
    surfaceVariant = DarkBackground3,
    onSurfaceVariant = MutedDark,
    error = StatusNegative,
    onError = ForegroundLight,
    outline = GlassBorderDark
)

@Composable
fun SparrowTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    val colorScheme = DarkColorScheme // Always use dark theme for Sparrow

    val view = LocalView.current
    if (!view.isInEditMode) {
        SideEffect {
            val window = (view.context as Activity).window
            window.statusBarColor = DarkBackground1.toArgb()
            window.navigationBarColor = DarkBackground1.toArgb()
            WindowCompat.getInsetsController(window, view).isAppearanceLightStatusBars = false
            WindowCompat.getInsetsController(window, view).isAppearanceLightNavigationBars = false
        }
    }

    MaterialTheme(
        colorScheme = colorScheme,
        typography = Typography,
        content = content
    )
}
