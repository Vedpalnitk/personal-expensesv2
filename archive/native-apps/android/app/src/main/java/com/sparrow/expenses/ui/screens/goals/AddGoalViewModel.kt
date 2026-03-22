package com.sparrow.expenses.ui.screens.goals

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.sparrow.expenses.data.repository.GoalRepository
import com.sparrow.expenses.data.repository.MetadataRepository
import com.sparrow.expenses.domain.model.Currency
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import javax.inject.Inject

@HiltViewModel
class AddGoalViewModel @Inject constructor(
    private val goalRepository: GoalRepository,
    private val metadataRepository: MetadataRepository
) : ViewModel() {

    data class AddGoalUiState(
        val name: String = "",
        val targetAmount: String = "",
        val currency: Currency = Currency.USD,
        val targetDate: LocalDate? = null,
        val notes: String = "",
        val isSaving: Boolean = false,
        val isSuccess: Boolean = false,
        val errorMessage: String? = null
    )

    private val _uiState = MutableStateFlow(AddGoalUiState())
    val uiState: StateFlow<AddGoalUiState> = _uiState.asStateFlow()

    init {
        loadCurrency()
    }

    private fun loadCurrency() {
        viewModelScope.launch {
            metadataRepository.getMetadata()
                .onSuccess { metadata ->
                    _uiState.value = _uiState.value.copy(
                        currency = metadata.currencies.primary
                    )
                }
        }
    }

    fun onNameChange(name: String) {
        _uiState.value = _uiState.value.copy(name = name, errorMessage = null)
    }

    fun onTargetAmountChange(amount: String) {
        // Only allow valid decimal input
        if (amount.isEmpty() || amount.matches(Regex("^\\d*\\.?\\d{0,2}$"))) {
            _uiState.value = _uiState.value.copy(targetAmount = amount, errorMessage = null)
        }
    }

    fun onCurrencyChange(currency: Currency) {
        _uiState.value = _uiState.value.copy(currency = currency)
    }

    fun onTargetDateChange(date: LocalDate?) {
        _uiState.value = _uiState.value.copy(targetDate = date)
    }

    fun onNotesChange(notes: String) {
        _uiState.value = _uiState.value.copy(notes = notes)
    }

    fun save() {
        val state = _uiState.value

        if (state.name.isBlank()) {
            _uiState.value = state.copy(errorMessage = "Goal name is required")
            return
        }

        val targetAmount = state.targetAmount.toDoubleOrNull()
        if (targetAmount == null || targetAmount <= 0) {
            _uiState.value = state.copy(errorMessage = "Please enter a valid target amount")
            return
        }

        viewModelScope.launch {
            _uiState.value = state.copy(isSaving = true, errorMessage = null)

            val targetDateString = state.targetDate?.format(DateTimeFormatter.ISO_LOCAL_DATE)

            goalRepository.createGoal(
                name = state.name,
                targetAmount = targetAmount,
                currency = state.currency,
                targetDate = targetDateString,
                notes = state.notes.takeIf { it.isNotBlank() }
            )
                .onSuccess {
                    _uiState.value = _uiState.value.copy(isSaving = false, isSuccess = true)
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        isSaving = false,
                        errorMessage = error.message ?: "Failed to create goal"
                    )
                }
        }
    }

    fun clearError() {
        _uiState.value = _uiState.value.copy(errorMessage = null)
    }
}
