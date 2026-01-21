package com.sparrow.expenses.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import com.sparrow.expenses.ui.theme.DarkBackground1
import com.sparrow.expenses.ui.theme.DarkBackground2
import com.sparrow.expenses.ui.theme.DarkBackground3
import com.sparrow.expenses.ui.theme.DarkBackground4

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
                    )
                )
            ),
        content = content
    )
}
