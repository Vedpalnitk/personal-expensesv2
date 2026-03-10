package com.sparrow.expenses.ui.screens.income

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
import androidx.compose.material.icons.filled.TrendingUp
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
import com.sparrow.expenses.domain.model.Income
import com.sparrow.expenses.ui.components.EmptyState
import com.sparrow.expenses.ui.components.ErrorMessage
import com.sparrow.expenses.ui.components.GlassCard
import com.sparrow.expenses.ui.components.GlassCardVariant
import com.sparrow.expenses.ui.components.GlimmerFab
import com.sparrow.expenses.ui.components.GlimmerTopBar
import com.sparrow.expenses.ui.components.GradientBackground
import com.sparrow.expenses.ui.components.LoadingIndicator
import com.sparrow.expenses.ui.theme.ForegroundDark
import com.sparrow.expenses.ui.theme.ForegroundLight
import com.sparrow.expenses.ui.theme.MutedDark
import com.sparrow.expenses.ui.theme.OverlayStrong
import com.sparrow.expenses.ui.theme.Spacing
import com.sparrow.expenses.ui.theme.StatusNegative
import com.sparrow.expenses.ui.theme.StatusPositive
import com.sparrow.expenses.util.CurrencyUtils

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun IncomeScreen(
    onAddIncome: () -> Unit,
    viewModel: IncomeViewModel = hiltViewModel()
) {
    val uiState by viewModel.uiState.collectAsState()

    GradientBackground {
        Scaffold(
            containerColor = Color.Transparent,
            topBar = { GlimmerTopBar(title = "Income", subtitle = "Follow inflow patterns") },
            floatingActionButton = {
                GlimmerFab(
                    onClick = onAddIncome,
                    containerColor = StatusPositive,
                    contentDescription = "Add income"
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
                uiState.incomeList.isEmpty() -> EmptyState(
                    message = "No income yet",
                    subtitle = "Use + to record your first income.",
                    icon = Icons.Default.TrendingUp,
                    modifier = Modifier.padding(paddingValues)
                )
                else -> IncomeContent(
                    uiState = uiState,
                    onDeleteIncome = { viewModel.deleteIncome(it) },
                    onCategorySelected = { viewModel.setSelectedCategory(it) },
                    modifier = Modifier.padding(paddingValues)
                )
            }
        }
    }
}

@Composable
private fun IncomeContent(
    uiState: IncomeViewModel.IncomeUiState,
    onDeleteIncome: (String) -> Unit,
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
                            color = StatusPositive
                        )
                        Text(
                            text = "${uiState.incomeList.size} income records",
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
                            IncomeCategoryChip(
                                label = "All",
                                selected = uiState.selectedCategoryId == null,
                                onClick = { onCategorySelected(null) }
                            )
                        }
                        items(uiState.categories) { category ->
                            IncomeCategoryChip(
                                label = category.name,
                                selected = uiState.selectedCategoryId == category.id,
                                onClick = { onCategorySelected(category.id) }
                            )
                        }
                    }
                }
            }

            uiState.incomeByDate.forEach { (date, incomeItems) ->
                item {
                    Text(
                        text = date,
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark,
                        modifier = Modifier.padding(top = Spacing.s, bottom = Spacing.xxs)
                    )
                }
                items(incomeItems, key = { it.id }) { income ->
                    IncomeItem(
                        income = income,
                        onDelete = { onDeleteIncome(income.id) }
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
private fun IncomeCategoryChip(
    label: String,
    selected: Boolean,
    onClick: () -> Unit
) {
    FilterChip(
        selected = selected,
        onClick = onClick,
        label = { Text(label) },
        colors = FilterChipDefaults.filterChipColors(
            selectedContainerColor = StatusPositive.copy(alpha = 0.2f),
            selectedLabelColor = ForegroundLight,
            containerColor = OverlayStrong.copy(alpha = 0.2f),
            labelColor = MutedDark
        ),
        border = FilterChipDefaults.filterChipBorder(
            enabled = true,
            selected = selected,
            borderColor = MutedDark.copy(alpha = 0.35f),
            selectedBorderColor = StatusPositive.copy(alpha = 0.6f)
        )
    )
}

@Composable
private fun IncomeItem(
    income: Income,
    onDelete: () -> Unit
) {
    var showDeleteDialog by remember { mutableStateOf(false) }

    if (showDeleteDialog) {
        AlertDialog(
            onDismissRequest = { showDeleteDialog = false },
            title = { Text("Delete income") },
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
                    text = income.description,
                    style = MaterialTheme.typography.bodyMedium,
                    color = ForegroundLight,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                if (!income.categoryName.isNullOrBlank()) {
                    Text(
                        text = income.categoryName ?: "",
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
                    text = "+${CurrencyUtils.formatAmount(income.amount, income.currency)}",
                    style = MaterialTheme.typography.titleMedium,
                    color = StatusPositive
                )
                IconButton(
                    onClick = { showDeleteDialog = true },
                    modifier = Modifier.size(32.dp)
                ) {
                    Icon(
                        imageVector = Icons.Default.Delete,
                        contentDescription = "Delete income",
                        tint = MutedDark
                    )
                }
            }
        }
    }
}
