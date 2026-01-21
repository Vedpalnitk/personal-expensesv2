package com.sparrow.expenses.ui.screens.income

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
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
import com.sparrow.expenses.domain.model.Income
import com.sparrow.expenses.ui.components.*
import com.sparrow.expenses.ui.theme.*
import com.sparrow.expenses.util.CurrencyUtils
import com.sparrow.expenses.util.DateUtils

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun IncomeScreen(
    onAddIncome: () -> Unit,
    viewModel: IncomeViewModel = hiltViewModel()
) {
    val uiState by viewModel.uiState.collectAsState()

    GradientBackground {
        Scaffold(
            containerColor = androidx.compose.ui.graphics.Color.Transparent,
            topBar = {
                TopAppBar(
                    title = {
                        Text(
                            "Income",
                            style = MaterialTheme.typography.headlineMedium,
                            color = ForegroundLight
                        )
                    },
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = androidx.compose.ui.graphics.Color.Transparent
                    )
                )
            },
            floatingActionButton = {
                FloatingActionButton(
                    onClick = onAddIncome,
                    containerColor = StatusPositive,
                    contentColor = ForegroundLight
                ) {
                    Icon(Icons.Default.Add, contentDescription = "Add Income")
                }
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
                    subtitle = "Tap + to add your first income",
                    icon = Icons.Default.TrendingUp,
                    modifier = Modifier.padding(paddingValues)
                )
                else -> IncomeContent(
                    uiState = uiState,
                    onRefresh = { viewModel.refresh() },
                    onDeleteIncome = { viewModel.deleteIncome(it) },
                    onCategorySelected = { viewModel.setSelectedCategory(it) },
                    modifier = Modifier.padding(paddingValues)
                )
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun IncomeContent(
    uiState: IncomeViewModel.IncomeUiState,
    onRefresh: () -> Unit,
    onDeleteIncome: (String) -> Unit,
    onCategorySelected: (String?) -> Unit,
    modifier: Modifier = Modifier
) {
    

    Box(
        
        
        
        modifier = modifier
    ) {
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = Spacing.md, vertical = Spacing.sm),
            verticalArrangement = Arrangement.spacedBy(Spacing.sm)
        ) {
            // Total amount card
            item {
                GlassCard(modifier = Modifier.fillMaxWidth()) {
                    Column {
                        Text(
                            text = "Total Income",
                            style = MaterialTheme.typography.labelMedium,
                            color = MutedDark
                        )
                        Spacer(modifier = Modifier.height(Spacing.xs))
                        Text(
                            text = CurrencyUtils.formatAmount(uiState.totalAmount, uiState.primaryCurrency),
                            style = MaterialTheme.typography.headlineMedium,
                            color = StatusPositive
                        )
                    }
                }
            }

            // Category filter
            if (uiState.categories.isNotEmpty()) {
                item {
                    LazyRow(
                        horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
                    ) {
                        item {
                            FilterChip(
                                selected = uiState.selectedCategoryId == null,
                                onClick = { onCategorySelected(null) },
                                label = { Text("All") },
                                colors = FilterChipDefaults.filterChipColors(
                                    selectedContainerColor = StatusPositive.copy(alpha = 0.2f),
                                    selectedLabelColor = StatusPositive
                                )
                            )
                        }
                        items(uiState.categories) { category ->
                            FilterChip(
                                selected = uiState.selectedCategoryId == category.id,
                                onClick = { onCategorySelected(category.id) },
                                label = { Text(category.name) },
                                colors = FilterChipDefaults.filterChipColors(
                                    selectedContainerColor = StatusPositive.copy(alpha = 0.2f),
                                    selectedLabelColor = StatusPositive
                                )
                            )
                        }
                    }
                }
            }

            // Income grouped by date
            uiState.incomeByDate.forEach { (date, incomeItems) ->
                item {
                    Text(
                        text = date,
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark,
                        modifier = Modifier.padding(top = Spacing.sm)
                    )
                }

                items(incomeItems, key = { it.id }) { income ->
                    IncomeItem(
                        income = income,
                        currency = uiState.primaryCurrency,
                        onDelete = { onDeleteIncome(income.id) }
                    )
                }
            }

            // Bottom padding for FAB
            item {
                Spacer(modifier = Modifier.height(80.dp))
            }
        }
    }
}

@Composable
private fun IncomeItem(
    income: Income,
    currency: com.sparrow.expenses.domain.model.Currency,
    onDelete: () -> Unit
) {
    var showDeleteDialog by remember { mutableStateOf(false) }

    if (showDeleteDialog) {
        AlertDialog(
            onDismissRequest = { showDeleteDialog = false },
            title = { Text("Delete Income") },
            text = { Text("Are you sure you want to delete this income?") },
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
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = income.description,
                    style = MaterialTheme.typography.bodyMedium,
                    color = ForegroundLight,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                if (income.categoryName != null) {
                    Text(
                        text = income.categoryName!!,
                        style = MaterialTheme.typography.labelSmall,
                        color = MutedDark
                    )
                }
            }
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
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
                        Icons.Default.Delete,
                        contentDescription = "Delete",
                        tint = MutedDark,
                        modifier = Modifier.size(18.dp)
                    )
                }
            }
        }
    }
}
