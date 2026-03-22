package com.sparrow.expenses.ui.screens.income

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.sparrow.expenses.data.repository.IncomeRepository
import com.sparrow.expenses.data.repository.MetadataRepository
import com.sparrow.expenses.domain.model.Currency
import com.sparrow.expenses.domain.model.Income
import com.sparrow.expenses.domain.model.TransactionCategory
import com.sparrow.expenses.util.DateUtils
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import java.time.LocalDate
import javax.inject.Inject

@HiltViewModel
class IncomeViewModel @Inject constructor(
    private val incomeRepository: IncomeRepository,
    private val metadataRepository: MetadataRepository
) : ViewModel() {

    data class IncomeUiState(
        val isLoading: Boolean = true,
        val errorMessage: String? = null,
        val incomeList: List<Income> = emptyList(),
        val categories: List<TransactionCategory> = emptyList(),
        val selectedCategoryId: String? = null,
        val primaryCurrency: Currency = Currency.USD,
        val startDate: LocalDate = DateUtils.startOfMonth(),
        val endDate: LocalDate = DateUtils.endOfMonth()
    ) {
        val filteredIncome: List<Income>
            get() = if (selectedCategoryId != null) {
                incomeList.filter { it.categoryId == selectedCategoryId }
            } else {
                incomeList
            }

        val totalAmount: Double
            get() = filteredIncome.sumOf { it.amount }

        val incomeByDate: Map<String, List<Income>>
            get() = filteredIncome
                .sortedByDescending { it.date }
                .groupBy { DateUtils.formatDisplayDate(it.date) }
    }

    private val _uiState = MutableStateFlow(IncomeUiState())
    val uiState: StateFlow<IncomeUiState> = _uiState.asStateFlow()

    init {
        loadIncome()
    }

    fun loadIncome() {
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(isLoading = true, errorMessage = null)

            val state = _uiState.value
            val startDate = DateUtils.toIsoString(state.startDate)
            val endDate = DateUtils.toIsoString(state.endDate)

            incomeRepository.getIncome(startDate, endDate)
                .onSuccess { (income, categories) ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        incomeList = income,
                        categories = categories
                    )
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        errorMessage = error.message ?: "Failed to load income"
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

    fun setSelectedCategory(categoryId: String?) {
        _uiState.value = _uiState.value.copy(selectedCategoryId = categoryId)
    }

    fun deleteIncome(id: String) {
        viewModelScope.launch {
            incomeRepository.deleteIncome(id)
                .onSuccess {
                    loadIncome()
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        errorMessage = error.message ?: "Failed to delete income"
                    )
                }
        }
    }

    fun refresh() {
        loadIncome()
    }
}
