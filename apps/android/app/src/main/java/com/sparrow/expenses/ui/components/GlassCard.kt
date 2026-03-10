package com.sparrow.expenses.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.unit.Dp
import com.sparrow.expenses.ui.theme.CardBackgroundDark
import com.sparrow.expenses.ui.theme.CardBackgroundEmphasis
import com.sparrow.expenses.ui.theme.CardBackgroundLight
import com.sparrow.expenses.ui.theme.Elevation
import com.sparrow.expenses.ui.theme.GlassBorderDark
import com.sparrow.expenses.ui.theme.Radius
import com.sparrow.expenses.ui.theme.Spacing

enum class GlassCardVariant {
    Standard,
    Emphasis,
    Subtle
}

@Composable
fun GlassCard(
    modifier: Modifier = Modifier,
    cornerRadius: Dp = Radius.md,
    padding: Dp = Spacing.md,
    variant: GlassCardVariant = GlassCardVariant.Standard,
    content: @Composable BoxScope.() -> Unit
) {
    val shape = RoundedCornerShape(cornerRadius)
    val (backgroundColors, borderColor, elevation) = when (variant) {
        GlassCardVariant.Standard -> Triple(
            listOf(CardBackgroundDark, CardBackgroundLight),
            GlassBorderDark,
            Elevation.medium
        )
        GlassCardVariant.Emphasis -> Triple(
            listOf(CardBackgroundEmphasis, CardBackgroundEmphasis),
            GlassBorderDark,
            Elevation.medium
        )
        GlassCardVariant.Subtle -> Triple(
            listOf(CardBackgroundLight, CardBackgroundLight),
            GlassBorderDark.copy(alpha = 0.6f),
            Elevation.low
        )
    }

    Box(
        modifier = modifier
            .shadow(elevation = elevation, shape = shape)
            .clip(shape)
            .background(
                brush = Brush.verticalGradient(backgroundColors)
            )
            .border(
                width = Spacing.xxs / 2,
                color = borderColor,
                shape = shape
            )
            .padding(padding),
        content = content
    )
}
