package com.sparrow.expenses.ui.screens.expenses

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
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import com.sparrow.expenses.domain.model.Recurrence
import com.sparrow.expenses.ui.components.*
import com.sparrow.expenses.ui.theme.*
import java.time.LocalDate
import java.time.format.DateTimeFormatter

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AddExpenseScreen(
    onNavigateBack: () -> Unit,
    isIncome: Boolean = false,
    viewModel: AddExpenseViewModel = hiltViewModel()
) {
    val uiState by viewModel.uiState.collectAsState()
    val snackbarHostState = remember { SnackbarHostState() }

    LaunchedEffect(uiState.isSuccess) {
        if (uiState.isSuccess) {
            onNavigateBack()
        }
    }

    LaunchedEffect(uiState.errorMessage) {
        uiState.errorMessage?.let { error ->
            snackbarHostState.showSnackbar(error)
            viewModel.clearError()
        }
    }

    GradientBackground {
        Scaffold(
            containerColor = androidx.compose.ui.graphics.Color.Transparent,
            topBar = {
                TopAppBar(
                    title = {
                        Text(
                            if (isIncome) "Add Income" else "Add Expense",
                            style = MaterialTheme.typography.headlineMedium,
                            color = ForegroundLight
                        )
                    },
                    navigationIcon = {
                        IconButton(onClick = onNavigateBack) {
                            Icon(
                                Icons.Default.Close,
                                contentDescription = "Close",
                                tint = ForegroundLight
                            )
                        }
                    },
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = androidx.compose.ui.graphics.Color.Transparent
                    )
                )
            },
            snackbarHost = {
                SnackbarHost(hostState = snackbarHostState) { data ->
                    Snackbar(
                        snackbarData = data,
                        containerColor = StatusNegative,
                        contentColor = ForegroundLight
                    )
                }
            }
        ) { paddingValues ->
            when {
                uiState.isLoading -> LoadingIndicator(modifier = Modifier.padding(paddingValues))
                else -> AddExpenseForm(
                    uiState = uiState,
                    isIncome = isIncome,
                    onDescriptionChange = viewModel::onDescriptionChange,
                    onAmountChange = viewModel::onAmountChange,
                    onDateChange = viewModel::onDateChange,
                    onCategoryChange = viewModel::onCategoryChange,
                    onAccountChange = viewModel::onAccountChange,
                    onRecurrenceChange = viewModel::onRecurrenceChange,
                    onSave = { viewModel.saveExpense(isIncome) },
                    modifier = Modifier.padding(paddingValues)
                )
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun AddExpenseForm(
    uiState: AddExpenseViewModel.AddExpenseUiState,
    isIncome: Boolean,
    onDescriptionChange: (String) -> Unit,
    onAmountChange: (String) -> Unit,
    onDateChange: (LocalDate) -> Unit,
    onCategoryChange: (String?) -> Unit,
    onAccountChange: (String?) -> Unit,
    onRecurrenceChange: (Recurrence) -> Unit,
    onSave: () -> Unit,
    modifier: Modifier = Modifier
) {
    var showDatePicker by remember { mutableStateOf(false) }
    val datePickerState = rememberDatePickerState(
        initialSelectedDateMillis = uiState.date.toEpochDay() * 24 * 60 * 60 * 1000
    )

    if (showDatePicker) {
        DatePickerDialog(
            onDismissRequest = { showDatePicker = false },
            confirmButton = {
                TextButton(onClick = {
                    datePickerState.selectedDateMillis?.let { millis ->
                        onDateChange(LocalDate.ofEpochDay(millis / (24 * 60 * 60 * 1000)))
                    }
                    showDatePicker = false
                }) {
                    Text("OK", color = AccentBlue)
                }
            },
            dismissButton = {
                TextButton(onClick = { showDatePicker = false }) {
                    Text("Cancel", color = MutedDark)
                }
            },
            colors = DatePickerDefaults.colors(
                containerColor = DarkBackground2
            )
        ) {
            DatePicker(
                state = datePickerState,
                colors = DatePickerDefaults.colors(
                    containerColor = DarkBackground2,
                    titleContentColor = ForegroundLight,
                    headlineContentColor = ForegroundLight,
                    weekdayContentColor = MutedDark,
                    dayContentColor = ForegroundLight,
                    selectedDayContainerColor = AccentBlue,
                    selectedDayContentColor = ForegroundLight,
                    todayContentColor = AccentBlue,
                    todayDateBorderColor = AccentBlue
                )
            )
        }
    }

    LazyColumn(
        modifier = modifier
            .fillMaxSize()
            .padding(horizontal = Spacing.md),
        verticalArrangement = Arrangement.spacedBy(Spacing.md),
        contentPadding = PaddingValues(vertical = Spacing.md)
    ) {
        // Amount input
        item {
            GlassCard(modifier = Modifier.fillMaxWidth()) {
                Column {
                    Text(
                        text = "Amount (${uiState.primaryCurrency.symbol})",
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark
                    )
                    Spacer(modifier = Modifier.height(Spacing.xs))
                    SparrowTextField(
                        value = uiState.amount,
                        onValueChange = onAmountChange,
                        label = "",
                        placeholder = "0.00",
                        keyboardType = KeyboardType.Decimal,
                        imeAction = ImeAction.Next
                    )
                }
            }
        }

        // Description input
        item {
            SparrowTextField(
                value = uiState.description,
                onValueChange = onDescriptionChange,
                label = "Description",
                placeholder = if (isIncome) "e.g., Salary, Freelance payment" else "e.g., Groceries, Dinner",
                imeAction = ImeAction.Done
            )
        }

        // Date picker
        item {
            GlassCard(
                modifier = Modifier.fillMaxWidth()
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text(
                            text = "Date",
                            style = MaterialTheme.typography.labelMedium,
                            color = MutedDark
                        )
                        Spacer(modifier = Modifier.height(Spacing.xs))
                        Text(
                            text = uiState.date.format(DateTimeFormatter.ofPattern("MMM d, yyyy")),
                            style = MaterialTheme.typography.bodyLarge,
                            color = ForegroundLight
                        )
                    }
                    IconButton(onClick = { showDatePicker = true }) {
                        Icon(
                            Icons.Default.CalendarToday,
                            contentDescription = "Select Date",
                            tint = AccentBlue
                        )
                    }
                }
            }
        }

        // Category selection
        item {
            val categories = if (isIncome) uiState.incomeCategories else uiState.expenseCategories

            if (categories.isNotEmpty()) {
                Column {
                    Text(
                        text = "Category",
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark
                    )
                    Spacer(modifier = Modifier.height(Spacing.sm))
                    LazyRow(
                        horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
                    ) {
                        item {
                            FilterChip(
                                selected = uiState.selectedCategoryId == null,
                                onClick = { onCategoryChange(null) },
                                label = { Text("None") },
                                colors = FilterChipDefaults.filterChipColors(
                                    selectedContainerColor = AccentBlue.copy(alpha = 0.2f),
                                    selectedLabelColor = AccentBlue,
                                    containerColor = CardBackgroundDark,
                                    labelColor = MutedDark
                                )
                            )
                        }
                        if (isIncome) {
                            items(uiState.incomeCategories) { category ->
                                FilterChip(
                                    selected = uiState.selectedCategoryId == category.id,
                                    onClick = { onCategoryChange(category.id) },
                                    label = { Text(category.name) },
                                    colors = FilterChipDefaults.filterChipColors(
                                        selectedContainerColor = AccentBlue.copy(alpha = 0.2f),
                                        selectedLabelColor = AccentBlue,
                                        containerColor = CardBackgroundDark,
                                        labelColor = MutedDark
                                    )
                                )
                            }
                        } else {
                            items(uiState.expenseCategories) { category ->
                                FilterChip(
                                    selected = uiState.selectedCategoryId == category.id,
                                    onClick = { onCategoryChange(category.id) },
                                    label = { Text(category.name) },
                                    colors = FilterChipDefaults.filterChipColors(
                                        selectedContainerColor = AccentBlue.copy(alpha = 0.2f),
                                        selectedLabelColor = AccentBlue,
                                        containerColor = CardBackgroundDark,
                                        labelColor = MutedDark
                                    )
                                )
                            }
                        }
                    }
                }
            }
        }

        // Account selection
        item {
            if (uiState.accounts.isNotEmpty()) {
                Column {
                    Text(
                        text = "Account",
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark
                    )
                    Spacer(modifier = Modifier.height(Spacing.sm))
                    LazyRow(
                        horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
                    ) {
                        item {
                            FilterChip(
                                selected = uiState.selectedAccountId == null,
                                onClick = { onAccountChange(null) },
                                label = { Text("None") },
                                colors = FilterChipDefaults.filterChipColors(
                                    selectedContainerColor = AccentCyan.copy(alpha = 0.2f),
                                    selectedLabelColor = AccentCyan,
                                    containerColor = CardBackgroundDark,
                                    labelColor = MutedDark
                                )
                            )
                        }
                        items(uiState.accounts) { account ->
                            FilterChip(
                                selected = uiState.selectedAccountId == account.id,
                                onClick = { onAccountChange(account.id) },
                                label = { Text(account.name) },
                                colors = FilterChipDefaults.filterChipColors(
                                    selectedContainerColor = AccentCyan.copy(alpha = 0.2f),
                                    selectedLabelColor = AccentCyan,
                                    containerColor = CardBackgroundDark,
                                    labelColor = MutedDark
                                )
                            )
                        }
                    }
                }
            }
        }

        // Recurrence
        item {
            Column {
                Text(
                    text = "Recurrence",
                    style = MaterialTheme.typography.labelMedium,
                    color = MutedDark
                )
                Spacer(modifier = Modifier.height(Spacing.sm))
                LazyRow(
                    horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
                ) {
                    items(Recurrence.entries) { recurrence ->
                        FilterChip(
                            selected = uiState.recurrence == recurrence,
                            onClick = { onRecurrenceChange(recurrence) },
                            label = { Text(recurrence.displayName) },
                            colors = FilterChipDefaults.filterChipColors(
                                selectedContainerColor = ChartPurple.copy(alpha = 0.2f),
                                selectedLabelColor = ChartPurple,
                                containerColor = CardBackgroundDark,
                                labelColor = MutedDark
                            )
                        )
                    }
                }
            }
        }

        // Save button
        item {
            Spacer(modifier = Modifier.height(Spacing.md))
            SparrowButton(
                text = if (isIncome) "Add Income" else "Add Expense",
                onClick = onSave,
                isLoading = uiState.isSaving,
                enabled = uiState.description.isNotBlank() && uiState.amount.isNotBlank(),
                containerColor = if (isIncome) StatusPositive else AccentBlue
            )
        }

        // Bottom padding
        item {
            Spacer(modifier = Modifier.height(Spacing.lg))
        }
    }
}
