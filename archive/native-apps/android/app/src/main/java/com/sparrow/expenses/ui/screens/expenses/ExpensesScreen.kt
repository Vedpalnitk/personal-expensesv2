package com.sparrow.expenses.ui.screens.expenses

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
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
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Receipt
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import com.sparrow.expenses.domain.model.Currency
import com.sparrow.expenses.domain.model.Expense
import com.sparrow.expenses.ui.components.EmptyState
import com.sparrow.expenses.ui.components.ErrorMessage
import com.sparrow.expenses.ui.components.GlassCard
import com.sparrow.expenses.ui.components.GlassCardVariant
import com.sparrow.expenses.ui.components.GlimmerFab
import com.sparrow.expenses.ui.components.GlimmerTopBar
import com.sparrow.expenses.ui.components.GradientBackground
import com.sparrow.expenses.ui.components.LoadingIndicator
import com.sparrow.expenses.ui.theme.AccentBlue
import com.sparrow.expenses.ui.theme.ForegroundDark
import com.sparrow.expenses.ui.theme.ForegroundLight
import com.sparrow.expenses.ui.theme.MutedDark
import com.sparrow.expenses.ui.theme.OverlayStrong
import com.sparrow.expenses.ui.theme.Spacing
import com.sparrow.expenses.ui.theme.StatusNegative
import com.sparrow.expenses.util.CurrencyUtils

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ExpensesScreen(
    onAddExpense: () -> Unit,
    viewModel: ExpensesViewModel = hiltViewModel()
) {
    val uiState by viewModel.uiState.collectAsState()

    GradientBackground {
        Scaffold(
            containerColor = Color.Transparent,
            topBar = { GlimmerTopBar(title = "Expenses", subtitle = "Track where money goes") },
            floatingActionButton = {
                GlimmerFab(
                    onClick = onAddExpense,
                    containerColor = AccentBlue,
                    contentDescription = "Add expense"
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
                uiState.expenses.isEmpty() -> EmptyState(
                    message = "No expenses yet",
                    subtitle = "Use + to record your first expense.",
                    icon = Icons.Default.Receipt,
                    modifier = Modifier.padding(paddingValues)
                )
                else -> ExpensesContent(
                    uiState = uiState,
                    onDeleteExpense = { viewModel.deleteExpense(it) },
                    onCategorySelected = { viewModel.setSelectedCategory(it) },
                    modifier = Modifier.padding(paddingValues)
                )
            }
        }
    }
}

@Composable
private fun ExpensesContent(
    uiState: ExpensesViewModel.ExpensesUiState,
    onDeleteExpense: (String) -> Unit,
    onCategorySelected: (String?) -> Unit,
    modifier: Modifier = Modifier
) {
    Box(modifier = modifier) {
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = Spacing.md, vertical = Spacing.sm),
            verticalArrangement = Arrangement.spacedBy(Spacing.sm)
        ) {
            item {
                GlassCard(
                    modifier = Modifier.fillMaxWidth(),
                    variant = GlassCardVariant.Emphasis
                ) {
                    Column {
                        Text(
                            text = "This month",
                            style = MaterialTheme.typography.labelMedium,
                            color = ForegroundDark
                        )
                        Spacer(modifier = Modifier.height(Spacing.xxs))
                        Text(
                            text = CurrencyUtils.formatAmount(uiState.totalAmount, uiState.primaryCurrency),
                            style = MaterialTheme.typography.headlineMedium,
                            color = StatusNegative
                        )
                        Text(
                            text = "${uiState.expenses.size} expense records",
                            style = MaterialTheme.typography.bodySmall,
                            color = MutedDark
                        )
                    }
                }
            }

            if (uiState.categories.isNotEmpty()) {
                item {
                    LazyRow(horizontalArrangement = Arrangement.spacedBy(Spacing.s)) {
                        item {
                            ExpenseCategoryChip(
                                label = "All",
                                selected = uiState.selectedCategory == null,
                                onClick = { onCategorySelected(null) }
                            )
                        }
                        items(uiState.categories) { category ->
                            ExpenseCategoryChip(
                                label = category,
                                selected = uiState.selectedCategory == category,
                                onClick = { onCategorySelected(category) }
                            )
                        }
                    }
                }
            }

            uiState.expensesByDate.forEach { (date, expenses) ->
                item {
                    Text(
                        text = date,
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark,
                        modifier = Modifier.padding(top = Spacing.s, bottom = Spacing.xxs)
                    )
                }
                items(expenses, key = { it.id }) { expense ->
                    ExpenseItem(
                        expense = expense,
                        fallbackCurrency = uiState.primaryCurrency,
                        onDelete = { onDeleteExpense(expense.id) }
                    )
                }
            }

            item {
                Spacer(modifier = Modifier.height(84.dp))
            }
        }
    }
}

@Composable
private fun ExpenseCategoryChip(
    label: String,
    selected: Boolean,
    onClick: () -> Unit
) {
    FilterChip(
        selected = selected,
        onClick = onClick,
        label = { Text(label) },
        colors = FilterChipDefaults.filterChipColors(
            selectedContainerColor = AccentBlue.copy(alpha = 0.2f),
            selectedLabelColor = ForegroundLight,
            containerColor = OverlayStrong.copy(alpha = 0.2f),
            labelColor = MutedDark
        ),
        border = FilterChipDefaults.filterChipBorder(
            enabled = true,
            selected = selected,
            borderColor = MutedDark.copy(alpha = 0.35f),
            selectedBorderColor = AccentBlue.copy(alpha = 0.6f)
        )
    )
}

@Composable
private fun ExpenseItem(
    expense: Expense,
    fallbackCurrency: Currency,
    onDelete: () -> Unit
) {
    var showDeleteDialog by remember { mutableStateOf(false) }

    if (showDeleteDialog) {
        AlertDialog(
            onDismissRequest = { showDeleteDialog = false },
            title = { Text("Delete expense") },
            text = { Text("This action cannot be undone.") },
            confirmButton = {
                TextButton(
                    onClick = {
                        onDelete()
                        showDeleteDialog = false
                    }
                ) {
                    Text("Delete", color = StatusNegative)
                }
            },
            dismissButton = {
                TextButton(onClick = { showDeleteDialog = false }) {
                    Text("Cancel")
                }
            }
        )
    }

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
            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(Spacing.xxs)
            ) {
                Text(
                    text = expense.description,
                    style = MaterialTheme.typography.bodyMedium,
                    color = ForegroundLight,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                if (!expense.category.isNullOrBlank()) {
                    Text(
                        text = expense.category ?: "",
                        style = MaterialTheme.typography.labelSmall,
                        color = MutedDark
                    )
                }
            }
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(Spacing.s)
            ) {
                Text(
                    text = CurrencyUtils.formatAmount(expense.amount, expense.currency ?: fallbackCurrency),
                    style = MaterialTheme.typography.titleMedium,
                    color = StatusNegative
                )
                IconButton(
                    onClick = { showDeleteDialog = true },
                    modifier = Modifier.size(32.dp)
                ) {
                    Icon(
                        imageVector = Icons.Default.Delete,
                        contentDescription = "Delete expense",
                        tint = MutedDark
                    )
                }
            }
        }
    }
}
