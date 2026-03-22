package com.sparrow.expenses.ui.screens.goals

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.sparrow.expenses.data.repository.GoalRepository
import com.sparrow.expenses.data.repository.MetadataRepository
import com.sparrow.expenses.domain.model.Currency
import com.sparrow.expenses.domain.model.Goal
import com.sparrow.expenses.domain.model.GoalStatus
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import javax.inject.Inject

@HiltViewModel
class GoalsViewModel @Inject constructor(
    private val goalRepository: GoalRepository,
    private val metadataRepository: MetadataRepository
) : ViewModel() {

    data class GoalsUiState(
        val isLoading: Boolean = true,
        val errorMessage: String? = null,
        val goals: List<Goal> = emptyList(),
        val primaryCurrency: Currency = Currency.USD,
        val selectedFilter: GoalFilter = GoalFilter.ACTIVE
    ) {
        val filteredGoals: List<Goal>
            get() = when (selectedFilter) {
                GoalFilter.ALL -> goals
                GoalFilter.ACTIVE -> goals.filter {
                    it.status == GoalStatus.NOT_STARTED || it.status == GoalStatus.IN_PROGRESS
                }
                GoalFilter.ACHIEVED -> goals.filter { it.status == GoalStatus.ACHIEVED }
            }
    }

    enum class GoalFilter {
        ALL, ACTIVE, ACHIEVED
    }

    private val _uiState = MutableStateFlow(GoalsUiState())
    val uiState: StateFlow<GoalsUiState> = _uiState.asStateFlow()

    init {
        loadGoals()
    }

    fun loadGoals() {
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(isLoading = true, errorMessage = null)

            goalRepository.getGoals()
                .onSuccess { goals ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        goals = goals
                    )
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        isLoading = false,
                        errorMessage = error.message ?: "Failed to load goals"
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

    fun setFilter(filter: GoalFilter) {
        _uiState.value = _uiState.value.copy(selectedFilter = filter)
    }

    fun deleteGoal(id: String) {
        viewModelScope.launch {
            goalRepository.deleteGoal(id)
                .onSuccess {
                    loadGoals()
                }
                .onFailure { error ->
                    _uiState.value = _uiState.value.copy(
                        errorMessage = error.message ?: "Failed to delete goal"
                    )
                }
        }
    }

    fun refresh() {
        loadGoals()
    }
}
