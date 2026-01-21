package com.sparrow.expenses.ui.screens.expenses

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.sparrow.expenses.data.repository.ExpenseRepository
import com.sparrow.expenses.data.repository.MetadataRepository
import com.sparrow.expenses.domain.model.Currency
import com.sparrow.expenses.domain.model.Expense
import com.sparrow.expenses.util.DateUtils
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import java.time.LocalDate
import javax.inject.Inject

@HiltViewModel
class ExpensesViewModel @Inject constructor(
    private val expenseRepository: ExpenseRepository,
    private val metadataRepository: MetadataRepository
) : ViewModel() {

    data class ExpensesUiState(
        val isLoading: Boolean = true,
        val errorMessage: String? = null,
        val expenses: List<Expense> = emptyList(),
        val categories: List<String> = emptyList(),
        val selectedCategory: String? = null,
        val primaryCurrency: Currency = Currency.USD,
        val startDate: LocalDate = DateUtils.startOfMonth(),
        val endDate: LocalDate = DateUtils.endOfMonth()
    ) {
        val filteredExpenses: List<Expense>
            get() = if (selectedCategory != null) {
                expenses.filter { it.category == selectedCategory }
            } else {
                expenses
            }

        val totalAmount: Double
            get() = filteredExpenses.sumOf { it.amount }

        val expensesByDate: Map<String, List<Expense>>
            get() = filteredExpenses
                .sortedByDescending { it.date }
                .groupBy { DateUtils.formatDisplayDate(it.date) }
    }

    private val _uiState = MutableStateFlow(ExpensesUiState())
    val uiState: StateFlow<ExpensesUiState> = _uiState.asStateFlow()

    init {
        loadExpenses()
    }

    fun loadExpenses() {
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(isLoading = true, errorMessage = null)

            val state = _uiState.value
            val startDate = DateUtils.toIsoString(state.startDate)
            val endDate = DateUtils.toIsoString(state.endDate)

            expenseRepository.getExpenses(startDate, endDate)
                .onSuccess { (expenses, categories) ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        expenses = expenses,
                        categories = categories
                    )
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        errorMessage = error.message ?: "Failed to load expenses"
                    )
                }

            // Load metadata for currency
            metadataRepository.getMetadata()
                .onSuccess { metadata ->
                    _uiState.value = _uiState.value.copy(
                        primaryCurrency = metadata.currencies.primary
                    )
                }
        }
    }

    fun setDateRange(startDate: LocalDate, endDate: LocalDate) {
        _uiState.value = _uiState.value.copy(startDate = startDate, endDate = endDate)
        loadExpenses()
    }

    fun setSelectedCategory(category: String?) {
        _uiState.value = _uiState.value.copy(selectedCategory = category)
    }

    fun deleteExpense(id: String) {
        viewModelScope.launch {
            expenseRepository.deleteExpense(id)
                .onSuccess {
                    loadExpenses()
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        errorMessage = error.message ?: "Failed to delete expense"
                    )
                }
        }
    }

    fun refresh() {
        loadExpenses()
    }
}
