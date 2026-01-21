package com.sparrow.expenses.ui.screens.budget

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import com.sparrow.expenses.domain.model.Budget
import com.sparrow.expenses.ui.components.*
import com.sparrow.expenses.ui.theme.*
import com.sparrow.expenses.util.CurrencyUtils
import com.sparrow.expenses.util.DateUtils

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BudgetScreen(
    viewModel: BudgetViewModel = hiltViewModel()
) {
    val uiState by viewModel.uiState.collectAsState()

    GradientBackground {
        Scaffold(
            containerColor = androidx.compose.ui.graphics.Color.Transparent,
            topBar = {
                TopAppBar(
                    title = {
                        Text(
                            "Budget",
                            style = MaterialTheme.typography.headlineMedium,
                            color = ForegroundLight
                        )
                    },
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = androidx.compose.ui.graphics.Color.Transparent
                    )
                )
            }
        ) { paddingValues ->
            when {
                uiState.isLoading -> LoadingIndicator(modifier = Modifier.padding(paddingValues))
                uiState.errorMessage != null -> ErrorMessage(
                    message = uiState.errorMessage!!,
                    onRetry = { viewModel.refresh() },
                    modifier = Modifier.padding(paddingValues)
                )
                uiState.budgets.isEmpty() -> EmptyState(
                    message = "No budgets set",
                    subtitle = "Create budgets to track your spending",
                    icon = Icons.Default.AccountBalanceWallet,
                    modifier = Modifier.padding(paddingValues)
                )
                else -> BudgetContent(
                    uiState = uiState,
                    onRefresh = { viewModel.refresh() },
                    onDeleteBudget = { viewModel.deleteBudget(it) },
                    modifier = Modifier.padding(paddingValues)
                )
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun BudgetContent(
    uiState: BudgetViewModel.BudgetUiState,
    onRefresh: () -> Unit,
    onDeleteBudget: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    

    Box(
        
        
        
        modifier = modifier
    ) {
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = Spacing.md, vertical = Spacing.sm),
            verticalArrangement = Arrangement.spacedBy(Spacing.md)
        ) {
            // Overview card
            item {
                GlassCard(modifier = Modifier.fillMaxWidth()) {
                    Column {
                        Text(
                            text = "Monthly Overview",
                            style = MaterialTheme.typography.titleMedium,
                            color = ForegroundLight
                        )
                        Spacer(modifier = Modifier.height(Spacing.sm))

                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Column {
                                Text(
                                    text = "Budget",
                                    style = MaterialTheme.typography.labelSmall,
                                    color = MutedDark
                                )
                                Text(
                                    text = CurrencyUtils.formatAmount(uiState.totalBudget, uiState.primaryCurrency),
                                    style = MaterialTheme.typography.titleLarge,
                                    color = ForegroundLight
                                )
                            }
                            Column(horizontalAlignment = Alignment.End) {
                                Text(
                                    text = "Spent",
                                    style = MaterialTheme.typography.labelSmall,
                                    color = MutedDark
                                )
                                Text(
                                    text = CurrencyUtils.formatAmount(uiState.totalSpent, uiState.primaryCurrency),
                                    style = MaterialTheme.typography.titleLarge,
                                    color = when {
                                        uiState.overallProgress > 1.0 -> StatusNegative
                                        uiState.overallProgress > 0.8 -> StatusWarning
                                        else -> StatusPositive
                                    }
                                )
                            }
                        }

                        Spacer(modifier = Modifier.height(Spacing.sm))

                        LinearProgressIndicator(
                            progress = { uiState.overallProgress.coerceIn(0.0, 1.0).toFloat() },
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(8.dp),
                            color = when {
                                uiState.overallProgress > 1.0 -> StatusNegative
                                uiState.overallProgress > 0.8 -> StatusWarning
                                else -> AccentBlue
                            },
                            trackColor = CardBackgroundDark
                        )

                        Spacer(modifier = Modifier.height(Spacing.xs))

                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Text(
                                text = "${(uiState.overallProgress * 100).toInt()}% used",
                                style = MaterialTheme.typography.labelSmall,
                                color = MutedDark
                            )
                            Text(
                                text = "${CurrencyUtils.formatAmount(uiState.totalBudget - uiState.totalSpent, uiState.primaryCurrency)} remaining",
                                style = MaterialTheme.typography.labelSmall,
                                color = if (uiState.totalBudget - uiState.totalSpent >= 0) StatusPositive else StatusNegative
                            )
                        }
                    }
                }
            }

            // Category budgets
            item {
                Text(
                    text = "Category Budgets",
                    style = MaterialTheme.typography.titleMedium,
                    color = ForegroundLight
                )
            }

            items(uiState.budgets, key = { it.id }) { budget ->
                BudgetItem(
                    budget = budget,
                    onDelete = { onDeleteBudget(budget.id) }
                )
            }

            // Bottom padding
            item {
                Spacer(modifier = Modifier.height(Spacing.lg))
            }
        }
    }
}

@Composable
private fun BudgetItem(
    budget: Budget,
    onDelete: () -> Unit
) {
    val spent = budget.spent ?: 0.0
    val progress = if (budget.amount > 0) spent / budget.amount else 0.0
    var showDeleteDialog by remember { mutableStateOf(false) }

    if (showDeleteDialog) {
        AlertDialog(
            onDismissRequest = { showDeleteDialog = false },
            title = { Text("Delete Budget") },
            text = { Text("Are you sure you want to delete this budget?") },
            confirmButton = {
                TextButton(onClick = {
                    onDelete()
                    showDeleteDialog = false
                }) {
                    Text("Delete", color = StatusNegative)
                }
            },
            dismissButton = {
                TextButton(onClick = { showDeleteDialog = false }) {
                    Text("Cancel")
                }
            },
            containerColor = DarkBackground3,
            titleContentColor = ForegroundLight,
            textContentColor = ForegroundDark
        )
    }

    GlassCard(
        modifier = Modifier.fillMaxWidth(),
        padding = Spacing.sm
    ) {
        Column {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = budget.categoryGroupName,
                    style = MaterialTheme.typography.bodyMedium,
                    color = ForegroundLight,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1f)
                )
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(Spacing.xs)
                ) {
                    Text(
                        text = "${CurrencyUtils.formatAmount(spent, budget.currency)} / ${CurrencyUtils.formatAmount(budget.amount, budget.currency)}",
                        style = MaterialTheme.typography.bodySmall,
                        color = MutedDark
                    )
                    IconButton(
                        onClick = { showDeleteDialog = true },
                        modifier = Modifier.size(28.dp)
                    ) {
                        Icon(
                            Icons.Default.Delete,
                            contentDescription = "Delete",
                            tint = MutedDark,
                            modifier = Modifier.size(16.dp)
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.height(Spacing.xs))

            LinearProgressIndicator(
                progress = { progress.coerceIn(0.0, 1.0).toFloat() },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(6.dp),
                color = when {
                    progress > 1.0 -> StatusNegative
                    progress > 0.8 -> StatusWarning
                    else -> AccentCyan
                },
                trackColor = CardBackgroundDark
            )
        }
    }
}
