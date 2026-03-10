package com.sparrow.expenses.ui.screens.moneyflow

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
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

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MoneyFlowScreen(
    viewModel: MoneyFlowViewModel = hiltViewModel()
) {
    val uiState by viewModel.uiState.collectAsState()

    GradientBackground {
        Scaffold(
            containerColor = androidx.compose.ui.graphics.Color.Transparent,
            topBar = {
                GlimmerTopBar(title = "Money Flow", subtitle = "Unified transaction stream")
            }
        ) { paddingValues ->
            when {
                uiState.isLoading -> LoadingIndicator(modifier = Modifier.padding(paddingValues))
                uiState.errorMessage != null -> ErrorMessage(
                    message = uiState.errorMessage!!,
                    onRetry = { viewModel.refresh() },
                    modifier = Modifier.padding(paddingValues)
                )
                uiState.entries.isEmpty() -> EmptyState(
                    message = "No transactions yet",
                    subtitle = "Your financial activity will appear here",
                    icon = Icons.Default.SwapHoriz,
                    modifier = Modifier.padding(paddingValues)
                )
                else -> MoneyFlowContent(
                    uiState = uiState,
                    onLoadMore = { viewModel.loadMore() },
                    onTypeFilterChange = { viewModel.setTypeFilter(it) },
                    onDeleteEntry = { id, type -> viewModel.deleteEntry(id, type) },
                    modifier = Modifier.padding(paddingValues)
                )
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun MoneyFlowContent(
    uiState: MoneyFlowViewModel.MoneyFlowUiState,
    onLoadMore: () -> Unit,
    onTypeFilterChange: (LedgerEntryType?) -> Unit,
    onDeleteEntry: (String, LedgerEntryType) -> Unit,
    modifier: Modifier = Modifier
) {
    
    val listState = rememberLazyListState()

    // Load more when reaching the end
    LaunchedEffect(listState) {
        snapshotFlow { listState.layoutInfo.visibleItemsInfo.lastOrNull()?.index }
            .collect { lastVisibleIndex ->
                val totalItems = listState.layoutInfo.totalItemsCount
                if (lastVisibleIndex != null && lastVisibleIndex >= totalItems - 3) {
                    onLoadMore()
                }
            }
    }

    Box(
        
        
        
        modifier = modifier
    ) {
        LazyColumn(
            state = listState,
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = Spacing.md, vertical = Spacing.sm),
            verticalArrangement = Arrangement.spacedBy(Spacing.sm)
        ) {
            // Filter chips
            item {
                LazyRow(
                    horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
                ) {
                    item {
                        FilterChip(
                            selected = uiState.selectedType == null,
                            onClick = { onTypeFilterChange(null) },
                            label = { Text("All") },
                            colors = FilterChipDefaults.filterChipColors(
                                selectedContainerColor = AccentBlue.copy(alpha = 0.2f),
                                selectedLabelColor = ForegroundLight,
                                containerColor = OverlayStrong.copy(alpha = 0.2f),
                                labelColor = MutedDark
                            ),
                            border = FilterChipDefaults.filterChipBorder(
                                enabled = true,
                                selected = uiState.selectedType == null,
                                borderColor = MutedDark.copy(alpha = 0.35f),
                                selectedBorderColor = AccentBlue.copy(alpha = 0.6f)
                            )
                        )
                    }
                    items(LedgerEntryType.entries) { type ->
                        FilterChip(
                            selected = uiState.selectedType == type,
                            onClick = { onTypeFilterChange(type) },
                            label = {
                                Text(
                                    when (type) {
                                        LedgerEntryType.EXPENSE -> "Expenses"
                                        LedgerEntryType.INCOME -> "Income"
                                        LedgerEntryType.INVESTMENT -> "Investments"
                                        LedgerEntryType.TRANSFER -> "Transfers"
                                    }
                                )
                            },
                            colors = FilterChipDefaults.filterChipColors(
                                selectedContainerColor = when (type) {
                                    LedgerEntryType.EXPENSE -> StatusNegative
                                    LedgerEntryType.INCOME -> StatusPositive
                                    else -> AccentBlue
                                }.copy(alpha = 0.2f),
                                selectedLabelColor = ForegroundLight,
                                containerColor = OverlayStrong.copy(alpha = 0.2f),
                                labelColor = MutedDark
                            ),
                            border = FilterChipDefaults.filterChipBorder(
                                enabled = true,
                                selected = uiState.selectedType == type,
                                borderColor = MutedDark.copy(alpha = 0.35f),
                                selectedBorderColor = when (type) {
                                    LedgerEntryType.EXPENSE -> StatusNegative.copy(alpha = 0.6f)
                                    LedgerEntryType.INCOME -> StatusPositive.copy(alpha = 0.6f)
                                    else -> AccentBlue.copy(alpha = 0.6f)
                                }
                            )
                        )
                    }
                }
            }

            // Entries grouped by date
            val entriesByDate = uiState.entries
                .groupBy { DateUtils.formatDisplayDate(it.date) }

            entriesByDate.forEach { (date, entries) ->
                item {
                    Text(
                        text = date,
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark,
                        modifier = Modifier.padding(top = Spacing.sm)
                    )
                }

                items(entries, key = { it.id }) { entry ->
                    LedgerEntryItem(
                        entry = entry,
                        onDelete = { onDeleteEntry(entry.id, entry.type) }
                    )
                }
            }

            // Loading more indicator
            if (uiState.isLoadingMore) {
                item {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(Spacing.md),
                        contentAlignment = Alignment.Center
                    ) {
                        SmallLoadingIndicator()
                    }
                }
            }

            // Bottom padding
            item {
                Spacer(modifier = Modifier.height(Spacing.lg))
            }
        }
    }
}

@Composable
private fun LedgerEntryItem(
    entry: LedgerEntry,
    onDelete: () -> Unit
) {
    var showDeleteDialog by remember { mutableStateOf(false) }

    if (showDeleteDialog) {
        AlertDialog(
            onDismissRequest = { showDeleteDialog = false },
            title = { Text("Delete entry") },
            text = { Text("This action cannot be undone.") },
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
                    Row(
                        horizontalArrangement = Arrangement.spacedBy(Spacing.xs)
                    ) {
                        entry.categoryName?.let { category ->
                            Text(
                                text = category,
                                style = MaterialTheme.typography.labelSmall,
                                color = MutedDark
                            )
                        }
                        entry.accountName?.let { account ->
                            if (entry.categoryName != null) {
                                Text(
                                    text = "•",
                                    style = MaterialTheme.typography.labelSmall,
                                    color = MutedDark
                                )
                            }
                            Text(
                                text = account,
                                style = MaterialTheme.typography.labelSmall,
                                color = MutedDark
                            )
                        }
                    }
                }
            }
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
            ) {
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
