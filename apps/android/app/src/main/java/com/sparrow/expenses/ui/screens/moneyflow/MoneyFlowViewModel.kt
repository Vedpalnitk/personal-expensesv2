package com.sparrow.expenses.ui.screens.moneyflow

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.sparrow.expenses.data.repository.LedgerRepository
import com.sparrow.expenses.data.repository.MetadataRepository
import com.sparrow.expenses.domain.model.Currency
import com.sparrow.expenses.domain.model.LedgerEntry
import com.sparrow.expenses.domain.model.LedgerEntryType
import com.sparrow.expenses.domain.model.Pagination
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import javax.inject.Inject

@HiltViewModel
class MoneyFlowViewModel @Inject constructor(
    private val ledgerRepository: LedgerRepository,
    private val metadataRepository: MetadataRepository
) : ViewModel() {

    data class MoneyFlowUiState(
        val isLoading: Boolean = true,
        val isLoadingMore: Boolean = false,
        val errorMessage: String? = null,
        val entries: List<LedgerEntry> = emptyList(),
        val pagination: Pagination? = null,
        val primaryCurrency: Currency = Currency.USD,
        val selectedType: LedgerEntryType? = null
    )

    private val _uiState = MutableStateFlow(MoneyFlowUiState())
    val uiState: StateFlow<MoneyFlowUiState> = _uiState.asStateFlow()

    private var currentPage = 1
    private val pageSize = 20

    init {
        loadLedger()
    }

    fun loadLedger(reset: Boolean = true) {
        viewModelScope.launch {
            if (reset) {
                currentPage = 1
                _uiState.value = _uiState.value.copy(isLoading = true, errorMessage = null)
            } else {
                _uiState.value = _uiState.value.copy(isLoadingMore = true)
            }

            val typeFilter = _uiState.value.selectedType?.name

            ledgerRepository.getLedger(
                page = currentPage,
                pageSize = pageSize,
                type = typeFilter
            )
                .onSuccess { (entries, pagination) ->
                    val updatedEntries = if (reset) {
                        entries
                    } else {
                        _uiState.value.entries + entries
                    }
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        isLoadingMore = false,
                        entries = updatedEntries,
                        pagination = pagination
                    )
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        isLoadingMore = false,
                        errorMessage = error.message ?: "Failed to load transactions"
                    )
                }

            if (reset) {
                metadataRepository.getMetadata()
                    .onSuccess { metadata ->
                        _uiState.value = _uiState.value.copy(
                            primaryCurrency = metadata.currencies.primary
                        )
                    }
            }
        }
    }

    fun loadMore() {
        val pagination = _uiState.value.pagination ?: return
        if (!pagination.hasMore || _uiState.value.isLoadingMore) return

        currentPage++
        loadLedger(reset = false)
    }

    fun setTypeFilter(type: LedgerEntryType?) {
        _uiState.value = _uiState.value.copy(selectedType = type)
        loadLedger()
    }

    fun deleteEntry(id: String, type: LedgerEntryType) {
        viewModelScope.launch {
            ledgerRepository.deleteEntry(id, type)
                .onSuccess {
                    loadLedger()
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        errorMessage = error.message ?: "Failed to delete entry"
                    )
                }
        }
    }

    fun refresh() {
        loadLedger()
    }
}
