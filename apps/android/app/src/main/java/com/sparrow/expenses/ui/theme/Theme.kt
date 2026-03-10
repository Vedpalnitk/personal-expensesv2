package com.sparrow.expenses.ui.theme

import android.app.Activity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat

private val LightColorScheme = lightColorScheme(
    primary = AccentBlue,
    onPrimary = OnAccent,
    primaryContainer = CardBackgroundEmphasis,
    onPrimaryContainer = ForegroundLight,
    secondary = AccentCyan,
    onSecondary = OnAccent,
    secondaryContainer = DarkBackground4,
    onSecondaryContainer = ForegroundLight,
    tertiary = ChartPurple,
    onTertiary = OnAccent,
    background = DarkBackground1,
    onBackground = ForegroundLight,
    surface = CardBackgroundDark,
    onSurface = ForegroundLight,
    surfaceVariant = CardBackgroundLight,
    onSurfaceVariant = MutedDark,
    error = StatusNegative,
    onError = Color.White,
    outline = GlassBorderDark
)

@Composable
fun SparrowTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    val colorScheme = LightColorScheme

    val view = LocalView.current
    if (!view.isInEditMode) {
        SideEffect {
            val window = (view.context as Activity).window
            window.statusBarColor = DarkBackground1.toArgb()
            window.navigationBarColor = DarkBackground1.toArgb()
            WindowCompat.getInsetsController(window, view).isAppearanceLightStatusBars = true
            WindowCompat.getInsetsController(window, view).isAppearanceLightNavigationBars = true
        }
    }

    MaterialTheme(
        colorScheme = colorScheme,
        typography = Typography,
        content = content
    )
}
