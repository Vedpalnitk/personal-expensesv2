package com.sparrow.expenses.ui.screens.income

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material.icons.filled.CalendarToday
import androidx.compose.material.icons.filled.Check
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import com.sparrow.expenses.domain.model.Currency
import com.sparrow.expenses.domain.model.Recurrence
import com.sparrow.expenses.domain.model.TransactionCategory
import com.sparrow.expenses.ui.components.*
import com.sparrow.expenses.ui.theme.*
import java.time.LocalDate
import java.time.format.DateTimeFormatter

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AddIncomeScreen(
    onNavigateBack: () -> Unit,
    viewModel: AddIncomeViewModel = hiltViewModel()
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
                            "Add Income",
                            style = MaterialTheme.typography.titleLarge,
                            color = ForegroundLight
                        )
                    },
                    navigationIcon = {
                        IconButton(onClick = onNavigateBack) {
                            Icon(
                                Icons.Default.ArrowBack,
                                contentDescription = "Back",
                                tint = ForegroundLight
                            )
                        }
                    },
                    actions = {
                        IconButton(
                            onClick = { viewModel.save() },
                            enabled = uiState.description.isNotBlank() && uiState.amount.isNotBlank()
                        ) {
                            Icon(
                                Icons.Default.Check,
                                contentDescription = "Save",
                                tint = if (uiState.description.isNotBlank() && uiState.amount.isNotBlank())
                                    StatusPositive else MutedDark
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
            if (uiState.isLoading) {
                LoadingIndicator(modifier = Modifier.padding(paddingValues))
            } else {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(paddingValues)
                        .padding(horizontal = Spacing.md)
                        .verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(Spacing.md)
                ) {
                    Spacer(modifier = Modifier.height(Spacing.sm))

                    // Amount
                    GlassCard(modifier = Modifier.fillMaxWidth()) {
                        Column {
                            Text(
                                text = "Amount (${uiState.currency.symbol})",
                                style = MaterialTheme.typography.labelMedium,
                                color = MutedDark
                            )
                            Spacer(modifier = Modifier.height(Spacing.xs))
                            OutlinedTextField(
                                value = uiState.amount,
                                onValueChange = { viewModel.onAmountChange(it) },
                                modifier = Modifier.fillMaxWidth(),
                                textStyle = MaterialTheme.typography.headlineMedium.copy(
                                    color = StatusPositive
                                ),
                                placeholder = {
                                    Text(
                                        "0.00",
                                        style = MaterialTheme.typography.headlineMedium,
                                        color = MutedDark
                                    )
                                },
                                keyboardOptions = KeyboardOptions(
                                    keyboardType = KeyboardType.Decimal,
                                    imeAction = ImeAction.Next
                                ),
                                singleLine = true,
                                colors = OutlinedTextFieldDefaults.colors(
                                    focusedBorderColor = StatusPositive,
                                    unfocusedBorderColor = GlassBorderDark,
                                    cursorColor = StatusPositive,
                                    focusedTextColor = StatusPositive,
                                    unfocusedTextColor = StatusPositive
                                )
                            )
                        }
                    }

                    // Description
                    SparrowTextField(
                        value = uiState.description,
                        onValueChange = { viewModel.onDescriptionChange(it) },
                        label = "Description",
                        placeholder = "What's this income from?",
                        imeAction = ImeAction.Next
                    )

                    // Category Selector (Required)
                    if (uiState.categories.isNotEmpty()) {
                        Column {
                            Text(
                                text = "Category *",
                                style = MaterialTheme.typography.labelMedium,
                                color = MutedDark
                            )
                            Spacer(modifier = Modifier.height(Spacing.sm))
                            LazyRow(
                                horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
                            ) {
                                items(uiState.categories) { category ->
                                    FilterChip(
                                        selected = uiState.categoryId == category.id,
                                        onClick = { viewModel.onCategoryChange(category.id) },
                                        label = { Text(category.name) },
                                        colors = FilterChipDefaults.filterChipColors(
                                            selectedContainerColor = StatusPositive.copy(alpha = 0.2f),
                                            selectedLabelColor = StatusPositive,
                                            containerColor = CardBackgroundDark,
                                            labelColor = MutedDark
                                        )
                                    )
                                }
                            }
                        }
                    }

                    // Date Picker
                    DateSelector(
                        selectedDate = uiState.date,
                        onDateSelected = { viewModel.onDateChange(it) }
                    )

                    // Currency Selector
                    Column {
                        Text(
                            text = "Currency",
                            style = MaterialTheme.typography.labelMedium,
                            color = MutedDark
                        )
                        Spacer(modifier = Modifier.height(Spacing.sm))
                        LazyRow(
                            horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
                        ) {
                            items(Currency.entries) { currency ->
                                FilterChip(
                                    selected = uiState.currency == currency,
                                    onClick = { viewModel.onCurrencyChange(currency) },
                                    label = { Text("${currency.symbol} ${currency.name}") },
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

                    // Recurrence Selector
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
                                    onClick = { viewModel.onRecurrenceChange(recurrence) },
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

                    Spacer(modifier = Modifier.height(Spacing.md))

                    // Save Button
                    SparrowButton(
                        text = "Add Income",
                        onClick = { viewModel.save() },
                        isLoading = uiState.isSaving,
                        enabled = uiState.description.isNotBlank() && uiState.amount.isNotBlank(),
                        containerColor = StatusPositive
                    )

                    Spacer(modifier = Modifier.height(Spacing.lg))
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun DateSelector(
    selectedDate: LocalDate,
    onDateSelected: (LocalDate) -> Unit
) {
    var showDatePicker by remember { mutableStateOf(false) }
    val datePickerState = rememberDatePickerState(
        initialSelectedDateMillis = selectedDate.toEpochDay() * 86400000L
    )

    if (showDatePicker) {
        DatePickerDialog(
            onDismissRequest = { showDatePicker = false },
            confirmButton = {
                TextButton(onClick = {
                    datePickerState.selectedDateMillis?.let { millis ->
                        onDateSelected(LocalDate.ofEpochDay(millis / 86400000L))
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
                    todayContentColor = AccentBlue,
                    todayDateBorderColor = AccentBlue
                )
            )
        }
    }

    GlassCard(modifier = Modifier.fillMaxWidth()) {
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
                    text = selectedDate.format(DateTimeFormatter.ofPattern("MMMM d, yyyy")),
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
