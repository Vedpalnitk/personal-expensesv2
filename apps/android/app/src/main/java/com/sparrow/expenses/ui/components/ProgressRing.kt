package com.sparrow.expenses.ui.components

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.sparrow.expenses.ui.theme.AccentCyan
import com.sparrow.expenses.ui.theme.CardBackgroundDark
import com.sparrow.expenses.ui.theme.ForegroundLight

@Composable
fun ProgressRing(
    progress: Float,
    modifier: Modifier = Modifier,
    size: Dp = 80.dp,
    strokeWidth: Dp = 8.dp,
    progressColor: Color = AccentCyan,
    trackColor: Color = CardBackgroundDark,
    showPercentage: Boolean = true
) {
    val animatedProgress by animateFloatAsState(
        targetValue = progress.coerceIn(0f, 1f),
        animationSpec = tween(durationMillis = 500),
        label = "progress"
    )

    Box(
        modifier = modifier.size(size),
        contentAlignment = Alignment.Center
    ) {
        Canvas(modifier = Modifier.size(size)) {
            val sweepAngle = animatedProgress * 360f
            val strokeWidthPx = strokeWidth.toPx()

            // Track
            drawArc(
                color = trackColor,
                startAngle = -90f,
                sweepAngle = 360f,
                useCenter = false,
                style = Stroke(width = strokeWidthPx, cap = StrokeCap.Round)
            )

            // Progress
            drawArc(
                color = progressColor,
                startAngle = -90f,
                sweepAngle = sweepAngle,
                useCenter = false,
                style = Stroke(width = strokeWidthPx, cap = StrokeCap.Round)
            )
        }

        if (showPercentage) {
            Text(
                text = "${(animatedProgress * 100).toInt()}%",
                style = MaterialTheme.typography.labelMedium,
                color = ForegroundLight
            )
        }
    }
}

@Composable
fun SmallProgressRing(
    progress: Float,
    modifier: Modifier = Modifier,
    progressColor: Color = AccentCyan
) {
    ProgressRing(
        progress = progress,
        modifier = modifier,
        size = 48.dp,
        strokeWidth = 4.dp,
        progressColor = progressColor,
        showPercentage = true
    )
}

@Composable
fun LargeProgressRing(
    progress: Float,
    modifier: Modifier = Modifier,
    progressColor: Color = AccentCyan
) {
    ProgressRing(
        progress = progress,
        modifier = modifier,
        size = 120.dp,
        strokeWidth = 12.dp,
        progressColor = progressColor,
        showPercentage = true
    )
}
