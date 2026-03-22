package com.sparrow.expenses.ui.screens.dashboard

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Flag
import androidx.compose.material.icons.filled.Receipt
import androidx.compose.material.icons.filled.ShowChart
import androidx.compose.material.icons.filled.SwapHoriz
import androidx.compose.material.icons.filled.TrendingDown
import androidx.compose.material.icons.filled.TrendingUp
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import com.sparrow.expenses.domain.model.Currency
import com.sparrow.expenses.domain.model.LedgerEntry
import com.sparrow.expenses.domain.model.LedgerEntryType
import com.sparrow.expenses.ui.components.ErrorMessage
import com.sparrow.expenses.ui.components.GlassCard
import com.sparrow.expenses.ui.components.GlassCardVariant
import com.sparrow.expenses.ui.components.GradientBackground
import com.sparrow.expenses.ui.components.LoadingIndicator
import com.sparrow.expenses.ui.components.SectionHeader
import com.sparrow.expenses.ui.theme.AccentBlue
import com.sparrow.expenses.ui.theme.AccentCyan
import com.sparrow.expenses.ui.theme.ForegroundDark
import com.sparrow.expenses.ui.theme.ForegroundLight
import com.sparrow.expenses.ui.theme.MutedDark
import com.sparrow.expenses.ui.theme.Spacing
import com.sparrow.expenses.ui.theme.StatusNegative
import com.sparrow.expenses.ui.theme.StatusPositive
import com.sparrow.expenses.ui.theme.StatusWarning
import com.sparrow.expenses.util.CurrencyUtils
import com.sparrow.expenses.util.DateUtils

@Composable
fun DashboardScreen(
    onNavigateToExpenses: () -> Unit,
    onNavigateToIncome: () -> Unit,
    onNavigateToGoals: () -> Unit,
    viewModel: DashboardViewModel = hiltViewModel()
) {
    val uiState by viewModel.uiState.collectAsState()

    GradientBackground {
        when {
            uiState.isLoading -> LoadingIndicator()
            uiState.errorMessage != null -> ErrorMessage(
                message = uiState.errorMessage!!,
                onRetry = { viewModel.refresh() }
            )
            else -> DashboardContent(
                uiState = uiState,
                onNavigateToExpenses = onNavigateToExpenses,
                onNavigateToIncome = onNavigateToIncome,
                onNavigateToGoals = onNavigateToGoals
            )
        }
    }
}

@Composable
private fun DashboardContent(
    uiState: DashboardViewModel.DashboardUiState,
    onNavigateToExpenses: () -> Unit,
    onNavigateToIncome: () -> Unit,
    onNavigateToGoals: () -> Unit
) {
    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .padding(horizontal = Spacing.md),
        contentPadding = PaddingValues(vertical = Spacing.md),
        verticalArrangement = Arrangement.spacedBy(Spacing.md)
    ) {
        item {
            Column(verticalArrangement = Arrangement.spacedBy(Spacing.xxs)) {
                Text(
                    text = "Sparrow",
                    style = MaterialTheme.typography.labelMedium,
                    color = MutedDark
                )
                Text(
                    text = "Financial Home",
                    style = MaterialTheme.typography.displaySmall,
                    color = ForegroundLight
                )
            }
        }

        item {
            HomeHeroCard(
                netThisMonth = uiState.netThisMonth,
                currency = uiState.primaryCurrency
            )
        }

        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(Spacing.md)
            ) {
                SummaryCard(
                    title = "Income",
                    amount = uiState.totalIncomeThisMonth,
                    currency = uiState.primaryCurrency,
                    icon = Icons.Default.TrendingUp,
                    iconTint = StatusPositive,
                    modifier = Modifier
                        .weight(1f)
                        .clickable(onClick = onNavigateToIncome)
                )
                SummaryCard(
                    title = "Expenses",
                    amount = uiState.totalExpensesThisMonth,
                    currency = uiState.primaryCurrency,
                    icon = Icons.Default.TrendingDown,
                    iconTint = StatusNegative,
                    modifier = Modifier
                        .weight(1f)
                        .clickable(onClick = onNavigateToExpenses)
                )
            }
        }

        if (uiState.budgets.isNotEmpty()) {
            item {
                GlassCard(
                    modifier = Modifier.fillMaxWidth(),
                    variant = GlassCardVariant.Standard
                ) {
                    Column {
                        SectionHeader(
                            title = "Budget health",
                            trailing = "${(uiState.budgetProgress * 100).toInt()}%"
                        )
                        LinearProgressIndicator(
                            progress = { uiState.budgetProgress.coerceIn(0.0, 1.0).toFloat() },
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(8.dp),
                            color = when {
                                uiState.budgetProgress > 1.0 -> StatusNegative
                                uiState.budgetProgress > 0.85 -> StatusWarning
                                else -> AccentBlue
                            }
                        )
                    }
                }
            }
        }

        if (uiState.activeGoals.isNotEmpty()) {
            item {
                GlassCard(
                    modifier = Modifier.fillMaxWidth(),
                    variant = GlassCardVariant.Subtle
                ) {
                    Column(verticalArrangement = Arrangement.spacedBy(Spacing.s)) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(
                                text = "Goals",
                                style = MaterialTheme.typography.titleMedium,
                                color = ForegroundLight
                            )
                            TextButton(onClick = onNavigateToGoals) {
                                Text("View all", color = AccentBlue)
                            }
                        }
                        uiState.activeGoals.take(3).forEach { goal ->
                            Column(verticalArrangement = Arrangement.spacedBy(Spacing.xxs)) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Text(
                                        text = goal.name,
                                        style = MaterialTheme.typography.bodyMedium,
                                        color = ForegroundLight,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                        modifier = Modifier.weight(1f)
                                    )
                                    Text(
                                        text = "${(goal.progress * 100).toInt()}%",
                                        style = MaterialTheme.typography.labelMedium,
                                        color = AccentCyan
                                    )
                                }
                                LinearProgressIndicator(
                                    progress = { goal.progress.toFloat() },
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .height(4.dp),
                                    color = AccentCyan
                                )
                            }
                        }
                    }
                }
            }
        }

        if (uiState.recentEntries.isNotEmpty()) {
            item {
                SectionHeader(title = "Recent activity")
            }
            items(uiState.recentEntries.take(6)) { entry ->
                TransactionItem(entry = entry)
            }
        }

        item {
            Spacer(modifier = Modifier.height(Spacing.lg))
        }
    }
}

@Composable
private fun HomeHeroCard(
    netThisMonth: Double,
    currency: Currency
) {
    GlassCard(
        modifier = Modifier.fillMaxWidth(),
        variant = GlassCardVariant.Emphasis
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(Spacing.xs)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(Spacing.xs),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(
                    imageVector = Icons.Default.Flag,
                    contentDescription = null,
                    tint = AccentCyan,
                    modifier = Modifier.size(16.dp)
                )
                Text(
                    text = "Home",
                    style = MaterialTheme.typography.labelLarge,
                    color = ForegroundDark
                )
            }
            Text(
                text = CurrencyUtils.formatAmountWithSign(
                    amount = netThisMonth,
                    currency = currency,
                    isNegative = netThisMonth < 0
                ),
                style = MaterialTheme.typography.displayMedium,
                color = if (netThisMonth < 0) StatusNegative else ForegroundLight
            )
            Text(
                text = "Net month delta",
                style = MaterialTheme.typography.bodySmall,
                color = MutedDark
            )
        }
    }
}

@Composable
private fun SummaryCard(
    title: String,
    amount: Double,
    currency: Currency,
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    iconTint: androidx.compose.ui.graphics.Color,
    modifier: Modifier = Modifier
) {
    GlassCard(
        modifier = modifier,
        variant = GlassCardVariant.Standard
    ) {
        Column(modifier = Modifier.fillMaxWidth()) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(Spacing.xs)
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = iconTint,
                    modifier = Modifier.size(18.dp)
                )
                Text(
                    text = title,
                    style = MaterialTheme.typography.labelMedium,
                    color = MutedDark
                )
            }
            Spacer(modifier = Modifier.height(Spacing.xs))
            Text(
                text = CurrencyUtils.formatAmount(amount, currency, showDecimals = false),
                style = MaterialTheme.typography.titleLarge,
                color = ForegroundLight
            )
        }
    }
}

@Composable
private fun TransactionItem(entry: LedgerEntry) {
    GlassCard(
        modifier = Modifier.fillMaxWidth(),
        padding = Spacing.sm,
        variant = GlassCardVariant.Subtle
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(Spacing.sm),
                modifier = Modifier.weight(1f)
            ) {
                Icon(
                    imageVector = when (entry.type) {
                        LedgerEntryType.EXPENSE -> Icons.Default.Receipt
                        LedgerEntryType.INCOME -> Icons.Default.TrendingUp
                        LedgerEntryType.INVESTMENT -> Icons.Default.ShowChart
                        LedgerEntryType.TRANSFER -> Icons.Default.SwapHoriz
                    },
                    contentDescription = null,
                    tint = when (entry.type) {
                        LedgerEntryType.EXPENSE -> StatusNegative
                        LedgerEntryType.INCOME -> StatusPositive
                        else -> AccentBlue
                    },
                    modifier = Modifier.size(20.dp)
                )
                Column {
                    Text(
                        text = entry.description,
                        style = MaterialTheme.typography.bodyMedium,
                        color = ForegroundLight,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                    Text(
                        text = DateUtils.formatShortDate(entry.date),
                        style = MaterialTheme.typography.labelSmall,
                        color = MutedDark
                    )
                }
            }
            Text(
                text = CurrencyUtils.formatAmountWithSign(
                    amount = entry.amount,
                    currency = entry.currency,
                    isNegative = entry.type == LedgerEntryType.EXPENSE
                ),
                style = MaterialTheme.typography.bodyMedium,
                color = when (entry.type) {
                    LedgerEntryType.EXPENSE -> StatusNegative
                    LedgerEntryType.INCOME -> StatusPositive
                    else -> ForegroundLight
                }
            )
        }
    }
}
