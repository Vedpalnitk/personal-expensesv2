package com.sparrow.expenses.ui.screens.income

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.sparrow.expenses.data.repository.IncomeRepository
import com.sparrow.expenses.data.repository.MetadataRepository
import com.sparrow.expenses.domain.model.Currency
import com.sparrow.expenses.domain.model.Recurrence
import com.sparrow.expenses.domain.model.TransactionCategory
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import javax.inject.Inject

@HiltViewModel
class AddIncomeViewModel @Inject constructor(
    private val incomeRepository: IncomeRepository,
    private val metadataRepository: MetadataRepository
) : ViewModel() {

    data class AddIncomeUiState(
        val description: String = "",
        val amount: String = "",
        val currency: Currency = Currency.USD,
        val date: LocalDate = LocalDate.now(),
        val categoryId: String? = null,
        val recurrence: Recurrence = Recurrence.NONE,
        val categories: List<TransactionCategory> = emptyList(),
        val isLoading: Boolean = true,
        val isSaving: Boolean = false,
        val isSuccess: Boolean = false,
        val errorMessage: String? = null
    )

    private val _uiState = MutableStateFlow(AddIncomeUiState())
    val uiState: StateFlow<AddIncomeUiState> = _uiState.asStateFlow()

    init {
        loadMetadata()
    }

    private fun loadMetadata() {
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(isLoading = true)

            metadataRepository.getMetadata()
                .onSuccess { metadata ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        categories = metadata.categories.income,
                        currency = metadata.currencies.primary
                    )
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        errorMessage = error.message ?: "Failed to load data"
                    )
                }
        }
    }

    fun onDescriptionChange(description: String) {
        _uiState.value = _uiState.value.copy(description = description, errorMessage = null)
    }

    fun onAmountChange(amount: String) {
        // Only allow valid decimal input
        if (amount.isEmpty() || amount.matches(Regex("^\\d*\\.?\\d{0,2}$"))) {
            _uiState.value = _uiState.value.copy(amount = amount, errorMessage = null)
        }
    }

    fun onCurrencyChange(currency: Currency) {
        _uiState.value = _uiState.value.copy(currency = currency)
    }

    fun onDateChange(date: LocalDate) {
        _uiState.value = _uiState.value.copy(date = date)
    }

    fun onCategoryChange(categoryId: String?) {
        _uiState.value = _uiState.value.copy(categoryId = categoryId)
    }

    fun onRecurrenceChange(recurrence: Recurrence) {
        _uiState.value = _uiState.value.copy(recurrence = recurrence)
    }

    fun save() {
        val state = _uiState.value

        if (state.description.isBlank()) {
            _uiState.value = state.copy(errorMessage = "Description is required")
            return
        }

        val amount = state.amount.toDoubleOrNull()
        if (amount == null || amount <= 0) {
            _uiState.value = state.copy(errorMessage = "Please enter a valid amount")
            return
        }

        if (state.categoryId == null) {
            _uiState.value = state.copy(errorMessage = "Please select a category")
            return
        }

        viewModelScope.launch {
            _uiState.value = state.copy(isSaving = true, errorMessage = null)

            val dateString = state.date.format(DateTimeFormatter.ISO_LOCAL_DATE)

            incomeRepository.createIncome(
                description = state.description,
                amount = amount,
                currency = state.currency,
                date = dateString,
                categoryId = state.categoryId,
                recurrence = state.recurrence
            )
                .onSuccess {
                    _uiState.value = _uiState.value.copy(isSaving = false, isSuccess = true)
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        isSaving = false,
                        errorMessage = error.message ?: "Failed to add income"
                    )
                }
        }
    }

    fun clearError() {
        _uiState.value = _uiState.value.copy(errorMessage = null)
    }
}
