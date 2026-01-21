package com.sparrow.expenses.ui.screens.dashboard

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import com.sparrow.expenses.domain.model.LedgerEntry
import com.sparrow.expenses.domain.model.LedgerEntryType
import com.sparrow.expenses.ui.components.*
import com.sparrow.expenses.ui.theme.*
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
            Text(
                text = "Dashboard",
                style = MaterialTheme.typography.headlineLarge,
                color = ForegroundLight,
                modifier = Modifier.padding(bottom = Spacing.sm)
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
                    modifier = Modifier.weight(1f)
                )
                SummaryCard(
                    title = "Expenses",
                    amount = uiState.totalExpensesThisMonth,
                    currency = uiState.primaryCurrency,
                    icon = Icons.Default.TrendingDown,
                    iconTint = StatusNegative,
                    modifier = Modifier.weight(1f)
                )
            }
        }

        item {
            GlassCard(modifier = Modifier.fillMaxWidth()) {
                Column {
                    Text(
                        text = "Net This Month",
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark
                    )
                    Spacer(modifier = Modifier.height(Spacing.xs))
                    Text(
                        text = CurrencyUtils.formatAmountWithSign(
                            uiState.netThisMonth,
                            uiState.primaryCurrency,
                            isNegative = uiState.netThisMonth < 0
                        ),
                        style = MaterialTheme.typography.headlineMedium,
                        color = if (uiState.netThisMonth >= 0) StatusPositive else StatusNegative
                    )
                }
            }
        }

        if (uiState.budgets.isNotEmpty()) {
            item {
                GlassCard(modifier = Modifier.fillMaxWidth()) {
                    Column {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(
                                text = "Budget Progress",
                                style = MaterialTheme.typography.titleMedium,
                                color = ForegroundLight
                            )
                            Text(
                                text = "${(uiState.budgetProgress * 100).toInt()}%",
                                style = MaterialTheme.typography.bodyMedium,
                                color = when {
                                    uiState.budgetProgress > 1.0 -> StatusNegative
                                    uiState.budgetProgress > 0.8 -> StatusWarning
                                    else -> StatusPositive
                                }
                            )
                        }
                        Spacer(modifier = Modifier.height(Spacing.sm))
                        LinearProgressIndicator(
                            progress = { uiState.budgetProgress.coerceIn(0.0, 1.0).toFloat() },
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(8.dp),
                            color = when {
                                uiState.budgetProgress > 1.0 -> StatusNegative
                                uiState.budgetProgress > 0.8 -> StatusWarning
                                else -> AccentBlue
                            },
                            trackColor = CardBackgroundDark
                        )
                    }
                }
            }
        }

        if (uiState.activeGoals.isNotEmpty()) {
            item {
                GlassCard(modifier = Modifier.fillMaxWidth()) {
                    Column {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(
                                text = "Active Goals",
                                style = MaterialTheme.typography.titleMedium,
                                color = ForegroundLight
                            )
                            TextButton(onClick = onNavigateToGoals) {
                                Text("View All", color = AccentBlue)
                            }
                        }
                        uiState.activeGoals.take(3).forEach { goal ->
                            Spacer(modifier = Modifier.height(Spacing.sm))
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(
                                    text = goal.name,
                                    style = MaterialTheme.typography.bodyMedium,
                                    color = ForegroundDark,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                    modifier = Modifier.weight(1f)
                                )
                                Text(
                                    text = "${(goal.progress * 100).toInt()}%",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = AccentCyan
                                )
                            }
                            LinearProgressIndicator(
                                progress = { goal.progress.toFloat() },
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(4.dp),
                                color = AccentCyan,
                                trackColor = CardBackgroundDark
                            )
                        }
                    }
                }
            }
        }

        if (uiState.recentEntries.isNotEmpty()) {
            item {
                Text(
                    text = "Recent Transactions",
                    style = MaterialTheme.typography.titleMedium,
                    color = ForegroundLight,
                    modifier = Modifier.padding(top = Spacing.sm)
                )
            }

            items(uiState.recentEntries.take(5)) { entry ->
                TransactionItem(entry = entry, currency = uiState.primaryCurrency)
            }
        }

        item {
            Spacer(modifier = Modifier.height(Spacing.lg))
        }
    }
}

@Composable
private fun SummaryCard(
    title: String,
    amount: Double,
    currency: com.sparrow.expenses.domain.model.Currency,
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    iconTint: androidx.compose.ui.graphics.Color,
    modifier: Modifier = Modifier
) {
    GlassCard(modifier = modifier) {
        Column(modifier = Modifier.fillMaxWidth()) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(Spacing.xs)
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = iconTint,
                    modifier = Modifier.size(20.dp)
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
private fun TransactionItem(
    entry: LedgerEntry,
    currency: com.sparrow.expenses.domain.model.Currency
) {
    GlassCard(
        modifier = Modifier.fillMaxWidth(),
        padding = Spacing.sm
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
                    modifier = Modifier.size(24.dp)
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
                    entry.amount,
                    entry.currency,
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
