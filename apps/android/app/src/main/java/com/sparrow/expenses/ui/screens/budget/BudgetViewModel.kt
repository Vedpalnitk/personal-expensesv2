package com.sparrow.expenses.ui.screens.budget

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.sparrow.expenses.data.repository.BudgetRepository
import com.sparrow.expenses.data.repository.MetadataRepository
import com.sparrow.expenses.domain.model.Budget
import com.sparrow.expenses.domain.model.CategoryGroup
import com.sparrow.expenses.domain.model.Currency
import com.sparrow.expenses.util.DateUtils
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import javax.inject.Inject

@HiltViewModel
class BudgetViewModel @Inject constructor(
    private val budgetRepository: BudgetRepository,
    private val metadataRepository: MetadataRepository
) : ViewModel() {

    data class BudgetUiState(
        val isLoading: Boolean = true,
        val errorMessage: String? = null,
        val budgets: List<Budget> = emptyList(),
        val categoryGroups: List<CategoryGroup> = emptyList(),
        val primaryCurrency: Currency = Currency.USD,
        val currentMonth: String = DateUtils.currentMonthString()
    ) {
        val totalBudget: Double
            get() = budgets.sumOf { it.amount }

        val totalSpent: Double
            get() = budgets.sumOf { it.spent ?: 0.0 }

        val overallProgress: Double
            get() = if (totalBudget > 0) totalSpent / totalBudget else 0.0
    }

    private val _uiState = MutableStateFlow(BudgetUiState())
    val uiState: StateFlow<BudgetUiState> = _uiState.asStateFlow()

    init {
        loadBudgets()
    }

    fun loadBudgets() {
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(isLoading = true, errorMessage = null)

            val state = _uiState.value

            budgetRepository.getBudgets(state.currentMonth)
                .onSuccess { (budgets, categoryGroups) ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        budgets = budgets,
                        categoryGroups = categoryGroups
                    )
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        errorMessage = error.message ?: "Failed to load budgets"
                    )
                }

            metadataRepository.getMetadata()
                .onSuccess { metadata ->
                    _uiState.value = _uiState.value.copy(
                        primaryCurrency = metadata.currencies.primary
                    )
                }
        }
    }

    fun deleteBudget(id: String) {
        viewModelScope.launch {
            budgetRepository.deleteBudget(id)
                .onSuccess {
                    loadBudgets()
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        errorMessage = error.message ?: "Failed to delete budget"
                    )
                }
        }
    }

    fun refresh() {
        loadBudgets()
    }
}
