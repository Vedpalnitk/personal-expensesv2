package com.sparrow.expenses.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import com.sparrow.expenses.ui.theme.DarkBackground1
import com.sparrow.expenses.ui.theme.DarkBackground2
import com.sparrow.expenses.ui.theme.DarkBackground3
import com.sparrow.expenses.ui.theme.DarkBackground4
import com.sparrow.expenses.ui.theme.AccentBlue
import com.sparrow.expenses.ui.theme.AccentCyan
import com.sparrow.expenses.ui.theme.OverlaySoft

@Composable
fun GradientBackground(
    modifier: Modifier = Modifier,
    content: @Composable BoxScope.() -> Unit
) {
    Box(
        modifier = modifier
            .fillMaxSize()
            .background(
                brush = Brush.linearGradient(
                    colors = listOf(
                        DarkBackground1,
                        DarkBackground2,
                        DarkBackground3,
                        DarkBackground4
                    ),
                    start = Offset(0f, 0f),
                    end = Offset(0f, 2400f)
                )
            )
            .background(
                brush = Brush.radialGradient(
                    colors = listOf(
                        AccentBlue.copy(alpha = 0.22f),
                        OverlaySoft.copy(alpha = 0.3f),
                        Color.Transparent
                    ),
                    center = Offset(x = 1020f, y = 120f),
                    radius = 640f
                )
            )
            .background(
                brush = Brush.radialGradient(
                    colors = listOf(
                        AccentCyan.copy(alpha = 0.2f),
                        Color.Transparent
                    ),
                    center = Offset(x = 120f, y = 2200f),
                    radius = 900f
                )
            )
            .background(
                brush = Brush.verticalGradient(
                    colors = listOf(
                        Color.Transparent,
                        OverlaySoft.copy(alpha = 0.2f)
                    )
                )
            ),
        content = content
    )
}
