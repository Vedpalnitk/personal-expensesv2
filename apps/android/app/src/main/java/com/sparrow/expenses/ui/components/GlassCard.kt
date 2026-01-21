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
import androidx.compose.ui.unit.Dp
import com.sparrow.expenses.ui.theme.CardBackgroundDark
import com.sparrow.expenses.ui.theme.GlassBorderDark
import com.sparrow.expenses.ui.theme.Radius
import com.sparrow.expenses.ui.theme.Spacing

@Composable
fun GlassCard(
    modifier: Modifier = Modifier,
    cornerRadius: Dp = Radius.md,
    padding: Dp = Spacing.md,
    content: @Composable BoxScope.() -> Unit
) {
    val shape = RoundedCornerShape(cornerRadius)

    Box(
        modifier = modifier
            .clip(shape)
            .background(CardBackgroundDark)
            .border(
                width = Spacing.xs / 6,
                color = GlassBorderDark,
                shape = shape
            )
            .padding(padding),
        content = content
    )
}
