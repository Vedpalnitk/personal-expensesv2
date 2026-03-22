package com.sparrow.expenses.ui.screens.expenses

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.sparrow.expenses.data.remote.api.CreateExpenseRequest
import com.sparrow.expenses.data.remote.api.CreateIncomeRequest
import com.sparrow.expenses.data.repository.ExpenseRepository
import com.sparrow.expenses.data.repository.IncomeRepository
import com.sparrow.expenses.data.repository.MetadataRepository
import com.sparrow.expenses.domain.model.*
import com.sparrow.expenses.util.DateUtils
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import java.time.LocalDate
import javax.inject.Inject

@HiltViewModel
class AddExpenseViewModel @Inject constructor(
    private val expenseRepository: ExpenseRepository,
    private val incomeRepository: IncomeRepository,
    private val metadataRepository: MetadataRepository
) : ViewModel() {

    data class AddExpenseUiState(
        val isLoading: Boolean = true,
        val isSaving: Boolean = false,
        val errorMessage: String? = null,
        val isSuccess: Boolean = false,
        val description: String = "",
        val amount: String = "",
        val date: LocalDate = LocalDate.now(),
        val selectedCategoryId: String? = null,
        val selectedAccountId: String? = null,
        val recurrence: Recurrence = Recurrence.NONE,
        val expenseCategories: List<ExpenseCategory> = emptyList(),
        val incomeCategories: List<TransactionCategory> = emptyList(),
        val accounts: List<UserAccount> = emptyList(),
        val primaryCurrency: Currency = Currency.USD
    )

    private val _uiState = MutableStateFlow(AddExpenseUiState())
    val uiState: StateFlow<AddExpenseUiState> = _uiState.asStateFlow()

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
                        expenseCategories = metadata.categories.expense,
                        incomeCategories = metadata.categories.income,
                        accounts = metadata.accounts,
                        primaryCurrency = metadata.currencies.primary
                    )
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        errorMessage = error.message ?: "Failed to load categories"
                    )
                }
        }
    }

    fun onDescriptionChange(description: String) {
        _uiState.value = _uiState.value.copy(description = description, errorMessage = null)
    }

    fun onAmountChange(amount: String) {
        // Only allow valid number input
        if (amount.isEmpty() || amount.matches(Regex("^\\d*\\.?\\d{0,2}$"))) {
            _uiState.value = _uiState.value.copy(amount = amount, errorMessage = null)
        }
    }

    fun onDateChange(date: LocalDate) {
        _uiState.value = _uiState.value.copy(date = date)
    }

    fun onCategoryChange(categoryId: String?) {
        _uiState.value = _uiState.value.copy(selectedCategoryId = categoryId)
    }

    fun onAccountChange(accountId: String?) {
        _uiState.value = _uiState.value.copy(selectedAccountId = accountId)
    }

    fun onRecurrenceChange(recurrence: Recurrence) {
        _uiState.value = _uiState.value.copy(recurrence = recurrence)
    }

    fun saveExpense(isIncome: Boolean = false) {
        val state = _uiState.value

        if (state.description.isBlank()) {
            _uiState.value = state.copy(errorMessage = "Description is required")
            return
        }

        val amountValue = state.amount.toDoubleOrNull()
        if (amountValue == null || amountValue <= 0) {
            _uiState.value = state.copy(errorMessage = "Please enter a valid amount")
            return
        }

        viewModelScope.launch {
            _uiState.value = state.copy(isSaving = true, errorMessage = null)

            val dateString = DateUtils.toIsoString(state.date)

            if (isIncome) {
                val request = CreateIncomeRequest(
                    description = state.description,
                    amount = amountValue,
                    currency = state.primaryCurrency,
                    date = dateString,
                    categoryId = state.selectedCategoryId,
                    accountId = state.selectedAccountId,
                    recurrence = state.recurrence
                )

                incomeRepository.createIncome(request)
                    .onSuccess {
                        _uiState.value = _uiState.value.copy(isSaving = false, isSuccess = true)
                    }
                    .onFailure { error ->
                        _uiState.value = _uiState.value.copy(
                            isSaving = false,
                            errorMessage = error.message ?: "Failed to save income"
                        )
                    }
            } else {
                val request = CreateExpenseRequest(
                    description = state.description,
                    amount = amountValue,
                    currency = state.primaryCurrency,
                    date = dateString,
                    categoryId = state.selectedCategoryId,
                    accountId = state.selectedAccountId,
                    recurrence = state.recurrence
                )

                expenseRepository.createExpense(request)
                    .onSuccess {
                        _uiState.value = _uiState.value.copy(isSaving = false, isSuccess = true)
                    }
                    .onFailure { error ->
                        _uiState.value = _uiState.value.copy(
                            isSaving = false,
                            errorMessage = error.message ?: "Failed to save expense"
                        )
                    }
            }
        }
    }

    fun clearError() {
        _uiState.value = _uiState.value.copy(errorMessage = null)
    }
}
