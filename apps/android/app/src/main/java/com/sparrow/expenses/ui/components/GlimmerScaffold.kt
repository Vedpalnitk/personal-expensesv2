package com.sparrow.expenses.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.FloatingActionButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import com.sparrow.expenses.ui.theme.AccentBlue
import com.sparrow.expenses.ui.theme.GlassBorderDark
import com.sparrow.expenses.ui.theme.ForegroundLight
import com.sparrow.expenses.ui.theme.MutedDark
import com.sparrow.expenses.ui.theme.OnAccent
import com.sparrow.expenses.ui.theme.Radius
import com.sparrow.expenses.ui.theme.Spacing

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun GlimmerTopBar(
    title: String,
    subtitle: String? = null,
    tag: String = "Sparrow"
) {
    TopAppBar(
        title = {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column {
                    Text(
                        text = title,
                        style = MaterialTheme.typography.headlineLarge,
                        color = ForegroundLight
                    )
                    if (subtitle != null) {
                        Text(
                            text = subtitle,
                            style = MaterialTheme.typography.labelMedium,
                            color = MutedDark
                        )
                    }
                }
                Surface(
                    color = AccentBlue,
                    shape = RoundedCornerShape(Radius.pill),
                    border = androidx.compose.foundation.BorderStroke(
                        width = Spacing.xxs / 2,
                        color = GlassBorderDark
                    )
                ) {
                    Text(
                        text = tag,
                        style = MaterialTheme.typography.labelSmall,
                        color = OnAccent,
                        modifier = Modifier.padding(horizontal = Spacing.sm, vertical = Spacing.xxs)
                    )
                }
            }
        },
        colors = TopAppBarDefaults.topAppBarColors(
            containerColor = Color.Transparent,
            titleContentColor = ForegroundLight
        )
    )
}

@Composable
fun GlimmerFab(
    onClick: () -> Unit,
    containerColor: Color = AccentBlue,
    contentDescription: String = "Add"
) {
    FloatingActionButton(
        onClick = onClick,
        containerColor = containerColor,
        contentColor = OnAccent,
        shape = CircleShape,
        elevation = FloatingActionButtonDefaults.elevation(
            defaultElevation = Spacing.sm,
            pressedElevation = Spacing.m
        )
    ) {
        Icon(
            imageVector = Icons.Default.Add,
            contentDescription = contentDescription
        )
    }
}

@Composable
fun SectionHeader(
    title: String,
    trailing: String? = null
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(bottom = Spacing.xxs),
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Text(
            text = title,
            style = MaterialTheme.typography.titleLarge,
            color = ForegroundLight
        )
        if (trailing != null) {
            Text(
                text = trailing,
                style = MaterialTheme.typography.labelMedium,
                color = MutedDark
            )
        }
    }
}
