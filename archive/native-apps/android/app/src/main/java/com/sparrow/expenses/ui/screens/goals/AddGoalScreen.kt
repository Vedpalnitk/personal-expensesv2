package com.sparrow.expenses.ui.screens.goals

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
import com.sparrow.expenses.ui.components.*
import com.sparrow.expenses.ui.theme.*
import java.time.LocalDate
import java.time.format.DateTimeFormatter

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AddGoalScreen(
    onNavigateBack: () -> Unit,
    viewModel: AddGoalViewModel = hiltViewModel()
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
                            "New Goal",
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
                            enabled = uiState.name.isNotBlank() && uiState.targetAmount.isNotBlank()
                        ) {
                            Icon(
                                Icons.Default.Check,
                                contentDescription = "Save",
                                tint = if (uiState.name.isNotBlank() && uiState.targetAmount.isNotBlank())
                                    AccentCyan else MutedDark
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
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(paddingValues)
                    .padding(horizontal = Spacing.md)
                    .verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(Spacing.md)
            ) {
                Spacer(modifier = Modifier.height(Spacing.sm))

                // Goal Name
                SparrowTextField(
                    value = uiState.name,
                    onValueChange = { viewModel.onNameChange(it) },
                    label = "Goal Name",
                    placeholder = "What are you saving for?",
                    imeAction = ImeAction.Next
                )

                // Target Amount
                GlassCard(modifier = Modifier.fillMaxWidth()) {
                    Column {
                        Text(
                            text = "Target Amount (${uiState.currency.symbol})",
                            style = MaterialTheme.typography.labelMedium,
                            color = MutedDark
                        )
                        Spacer(modifier = Modifier.height(Spacing.xs))
                        OutlinedTextField(
                            value = uiState.targetAmount,
                            onValueChange = { viewModel.onTargetAmountChange(it) },
                            modifier = Modifier.fillMaxWidth(),
                            textStyle = MaterialTheme.typography.headlineMedium.copy(
                                color = AccentCyan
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
                                focusedBorderColor = AccentCyan,
                                unfocusedBorderColor = GlassBorderDark,
                                cursorColor = AccentCyan,
                                focusedTextColor = AccentCyan,
                                unfocusedTextColor = AccentCyan
                            )
                        )
                    }
                }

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

                // Target Date (Optional)
                TargetDateSelector(
                    selectedDate = uiState.targetDate,
                    onDateSelected = { viewModel.onTargetDateChange(it) }
                )

                // Notes (Optional)
                GlassCard(modifier = Modifier.fillMaxWidth()) {
                    Column {
                        Text(
                            text = "Notes (Optional)",
                            style = MaterialTheme.typography.labelMedium,
                            color = MutedDark
                        )
                        Spacer(modifier = Modifier.height(Spacing.xs))
                        OutlinedTextField(
                            value = uiState.notes,
                            onValueChange = { viewModel.onNotesChange(it) },
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(120.dp),
                            placeholder = {
                                Text(
                                    "Add any notes about this goal...",
                                    color = MutedDark
                                )
                            },
                            colors = OutlinedTextFieldDefaults.colors(
                                focusedBorderColor = AccentBlue,
                                unfocusedBorderColor = GlassBorderDark,
                                focusedTextColor = ForegroundLight,
                                unfocusedTextColor = ForegroundLight,
                                cursorColor = AccentBlue
                            ),
                            maxLines = 5
                        )
                    }
                }

                Spacer(modifier = Modifier.height(Spacing.md))

                // Save Button
                SparrowButton(
                    text = "Create Goal",
                    onClick = { viewModel.save() },
                    isLoading = uiState.isSaving,
                    enabled = uiState.name.isNotBlank() && uiState.targetAmount.isNotBlank(),
                    containerColor = AccentCyan
                )

                Spacer(modifier = Modifier.height(Spacing.lg))
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun TargetDateSelector(
    selectedDate: LocalDate?,
    onDateSelected: (LocalDate?) -> Unit
) {
    var showDatePicker by remember { mutableStateOf(false) }
    var hasTargetDate by remember { mutableStateOf(selectedDate != null) }
    val datePickerState = rememberDatePickerState(
        initialSelectedDateMillis = (selectedDate ?: LocalDate.now().plusMonths(6)).toEpochDay() * 86400000L
    )

    if (showDatePicker) {
        DatePickerDialog(
            onDismissRequest = { showDatePicker = false },
            confirmButton = {
                TextButton(onClick = {
                    datePickerState.selectedDateMillis?.let { millis ->
                        onDateSelected(LocalDate.ofEpochDay(millis / 86400000L))
                        hasTargetDate = true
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
                    selectedDayContainerColor = AccentCyan,
                    todayContentColor = AccentCyan,
                    todayDateBorderColor = AccentCyan
                )
            )
        }
    }

    GlassCard(modifier = Modifier.fillMaxWidth()) {
        Column {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "Target Date (Optional)",
                    style = MaterialTheme.typography.labelMedium,
                    color = MutedDark
                )
                Switch(
                    checked = hasTargetDate,
                    onCheckedChange = { checked ->
                        hasTargetDate = checked
                        if (!checked) {
                            onDateSelected(null)
                        } else {
                            showDatePicker = true
                        }
                    },
                    colors = SwitchDefaults.colors(
                        checkedThumbColor = AccentCyan,
                        checkedTrackColor = AccentCyan.copy(alpha = 0.3f),
                        uncheckedThumbColor = MutedDark,
                        uncheckedTrackColor = CardBackgroundDark
                    )
                )
            }
            if (hasTargetDate && selectedDate != null) {
                Spacer(modifier = Modifier.height(Spacing.sm))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = selectedDate.format(DateTimeFormatter.ofPattern("MMMM d, yyyy")),
                        style = MaterialTheme.typography.bodyLarge,
                        color = ForegroundLight
                    )
                    IconButton(onClick = { showDatePicker = true }) {
                        Icon(
                            Icons.Default.CalendarToday,
                            contentDescription = "Change Date",
                            tint = AccentCyan
                        )
                    }
                }
            }
        }
    }
}
