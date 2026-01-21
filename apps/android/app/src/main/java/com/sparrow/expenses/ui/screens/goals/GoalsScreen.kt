package com.sparrow.expenses.ui.screens.goals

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
import com.sparrow.expenses.domain.model.Goal
import com.sparrow.expenses.domain.model.GoalStatus
import com.sparrow.expenses.ui.components.*
import com.sparrow.expenses.ui.theme.*
import com.sparrow.expenses.util.CurrencyUtils
import com.sparrow.expenses.util.DateUtils

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun GoalsScreen(
    onAddGoal: () -> Unit,
    onEditGoal: (String) -> Unit = {},
    viewModel: GoalsViewModel = hiltViewModel()
) {
    val uiState by viewModel.uiState.collectAsState()

    GradientBackground {
        Scaffold(
            containerColor = androidx.compose.ui.graphics.Color.Transparent,
            topBar = {
                TopAppBar(
                    title = {
                        Text(
                            "Goals",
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
                    onClick = onAddGoal,
                    containerColor = AccentCyan,
                    contentColor = ForegroundLight
                ) {
                    Icon(Icons.Default.Add, contentDescription = "Add Goal")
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
                uiState.goals.isEmpty() -> EmptyState(
                    message = "No goals yet",
                    subtitle = "Tap + to create your first goal",
                    icon = Icons.Default.Flag,
                    modifier = Modifier.padding(paddingValues)
                )
                else -> GoalsContent(
                    uiState = uiState,
                    onRefresh = { viewModel.refresh() },
                    onDeleteGoal = { viewModel.deleteGoal(it) },
                    onFilterChange = { viewModel.setFilter(it) },
                    modifier = Modifier.padding(paddingValues)
                )
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun GoalsContent(
    uiState: GoalsViewModel.GoalsUiState,
    onRefresh: () -> Unit,
    onDeleteGoal: (String) -> Unit,
    onFilterChange: (GoalsViewModel.GoalFilter) -> Unit,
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
            // Filter chips
            item {
                LazyRow(
                    horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
                ) {
                    items(GoalsViewModel.GoalFilter.entries) { filter ->
                        FilterChip(
                            selected = uiState.selectedFilter == filter,
                            onClick = { onFilterChange(filter) },
                            label = {
                                Text(
                                    when (filter) {
                                        GoalsViewModel.GoalFilter.ALL -> "All"
                                        GoalsViewModel.GoalFilter.ACTIVE -> "Active"
                                        GoalsViewModel.GoalFilter.ACHIEVED -> "Achieved"
                                    }
                                )
                            },
                            colors = FilterChipDefaults.filterChipColors(
                                selectedContainerColor = AccentCyan.copy(alpha = 0.2f),
                                selectedLabelColor = AccentCyan
                            )
                        )
                    }
                }
            }

            // Goals list
            items(uiState.filteredGoals, key = { it.id }) { goal ->
                GoalItem(
                    goal = goal,
                    onDelete = { onDeleteGoal(goal.id) }
                )
            }

            // Bottom padding for FAB
            item {
                Spacer(modifier = Modifier.height(80.dp))
            }
        }
    }
}

@Composable
private fun GoalItem(
    goal: Goal,
    onDelete: () -> Unit
) {
    var showDeleteDialog by remember { mutableStateOf(false) }

    if (showDeleteDialog) {
        AlertDialog(
            onDismissRequest = { showDeleteDialog = false },
            title = { Text("Delete Goal") },
            text = { Text("Are you sure you want to delete this goal?") },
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

    GlassCard(modifier = Modifier.fillMaxWidth()) {
        Column {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
                ) {
                    Icon(
                        imageVector = when (goal.status) {
                            GoalStatus.ACHIEVED -> Icons.Default.CheckCircle
                            GoalStatus.ABANDONED -> Icons.Default.Cancel
                            else -> Icons.Default.Flag
                        },
                        contentDescription = null,
                        tint = when (goal.status) {
                            GoalStatus.ACHIEVED -> StatusPositive
                            GoalStatus.ABANDONED -> StatusNegative
                            else -> AccentCyan
                        },
                        modifier = Modifier.size(24.dp)
                    )
                    Text(
                        text = goal.name,
                        style = MaterialTheme.typography.titleMedium,
                        color = ForegroundLight,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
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

            Spacer(modifier = Modifier.height(Spacing.sm))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = CurrencyUtils.formatAmount(goal.currentAmount, goal.currency),
                    style = MaterialTheme.typography.bodyLarge,
                    color = AccentCyan
                )
                Text(
                    text = "of ${CurrencyUtils.formatAmount(goal.targetAmount, goal.currency)}",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MutedDark
                )
            }

            Spacer(modifier = Modifier.height(Spacing.xs))

            LinearProgressIndicator(
                progress = { goal.progress.toFloat() },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(8.dp),
                color = when (goal.status) {
                    GoalStatus.ACHIEVED -> StatusPositive
                    GoalStatus.ABANDONED -> StatusNegative
                    else -> AccentCyan
                },
                trackColor = CardBackgroundDark
            )

            Spacer(modifier = Modifier.height(Spacing.xs))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = "${(goal.progress * 100).toInt()}% complete",
                    style = MaterialTheme.typography.labelSmall,
                    color = MutedDark
                )
                goal.targetDate?.let { targetDate ->
                    Text(
                        text = "Target: ${DateUtils.formatDisplayDate(targetDate)}",
                        style = MaterialTheme.typography.labelSmall,
                        color = MutedDark
                    )
                }
            }

            goal.notes?.let { notes ->
                Spacer(modifier = Modifier.height(Spacing.sm))
                Text(
                    text = notes,
                    style = MaterialTheme.typography.bodySmall,
                    color = MutedDark.copy(alpha = 0.7f),
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis
                )
            }
        }
    }
}
