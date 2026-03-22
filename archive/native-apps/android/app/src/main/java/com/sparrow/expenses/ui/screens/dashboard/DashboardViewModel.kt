package com.sparrow.expenses.ui.screens.dashboard

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.sparrow.expenses.data.repository.AccountRepository
import com.sparrow.expenses.data.repository.BudgetRepository
import com.sparrow.expenses.data.repository.ExpenseRepository
import com.sparrow.expenses.data.repository.GoalRepository
import com.sparrow.expenses.data.repository.IncomeRepository
import com.sparrow.expenses.data.repository.LedgerRepository
import com.sparrow.expenses.data.repository.MetadataRepository
import com.sparrow.expenses.domain.model.*
import com.sparrow.expenses.util.DateUtils
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.async
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import java.time.LocalDate
import javax.inject.Inject

@HiltViewModel
class DashboardViewModel @Inject constructor(
    private val expenseRepository: ExpenseRepository,
    private val incomeRepository: IncomeRepository,
    private val budgetRepository: BudgetRepository,
    private val goalRepository: GoalRepository,
    private val accountRepository: AccountRepository,
    private val ledgerRepository: LedgerRepository,
    private val metadataRepository: MetadataRepository
) : ViewModel() {

    data class DashboardUiState(
        val isLoading: Boolean = true,
        val errorMessage: String? = null,
        val expenses: List<Expense> = emptyList(),
        val income: List<Income> = emptyList(),
        val budgets: List<Budget> = emptyList(),
        val goals: List<Goal> = emptyList(),
        val accounts: List<UserAccount> = emptyList(),
        val recentEntries: List<LedgerEntry> = emptyList(),
        val primaryCurrency: Currency = Currency.USD,
        val secondaryCurrency: Currency? = null
    ) {
        val totalExpensesThisMonth: Double
            get() = expenses
                .filter { DateUtils.isThisMonth(it.date) }
                .sumOf { it.amount }

        val totalIncomeThisMonth: Double
            get() = income
                .filter { DateUtils.isThisMonth(it.date) }
                .sumOf { it.amount }

        val netThisMonth: Double
            get() = totalIncomeThisMonth - totalExpensesThisMonth

        val recentExpenses: List<Expense>
            get() = expenses.take(5)

        val expensesByCategory: List<Pair<String, Double>>
            get() = expenses
                .filter { DateUtils.isThisMonth(it.date) }
                .groupBy { it.category ?: "Uncategorized" }
                .map { (category, items) -> category to items.sumOf { it.amount } }
                .sortedByDescending { it.second }
                .take(5)

        val budgetProgress: Double
            get() {
                val totalBudget = budgets.sumOf { it.amount }
                val totalSpent = budgets.sumOf { it.spent ?: 0.0 }
                return if (totalBudget > 0) totalSpent / totalBudget else 0.0
            }

        val activeGoals: List<Goal>
            get() = goals.filter { it.status == GoalStatus.IN_PROGRESS }

        val totalBalance: Double
            get() = accounts.sumOf { it.balance ?: 0.0 }
    }

    private val _uiState = MutableStateFlow(DashboardUiState())
    val uiState: StateFlow<DashboardUiState> = _uiState.asStateFlow()

    init {
        loadDashboardData()
    }

    fun loadDashboardData() {
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(isLoading = true, errorMessage = null)

            val now = LocalDate.now()
            val startOfMonth = DateUtils.toIsoString(DateUtils.startOfMonth(now))
            val endOfMonth = DateUtils.toIsoString(DateUtils.endOfMonth(now))

            try {
                val expensesDeferred = async { expenseRepository.getExpenses(startOfMonth, endOfMonth) }
                val incomeDeferred = async { incomeRepository.getIncome(startOfMonth, endOfMonth) }
                val budgetsDeferred = async { budgetRepository.getBudgets(DateUtils.currentMonthString()) }
                val goalsDeferred = async { goalRepository.getGoals() }
                val accountsDeferred = async { accountRepository.getAccounts() }
                val ledgerDeferred = async { ledgerRepository.getLedger(page = 1, pageSize = 10) }
                val metadataDeferred = async { metadataRepository.getMetadata() }

                val expensesResult = expensesDeferred.await()
                val incomeResult = incomeDeferred.await()
                val budgetsResult = budgetsDeferred.await()
                val goalsResult = goalsDeferred.await()
                val accountsResult = accountsDeferred.await()
                val ledgerResult = ledgerDeferred.await()
                val metadataResult = metadataDeferred.await()

                _uiState.value = _uiState.value.copy(
                    isLoading = false,
                    expenses = expensesResult.getOrDefault(Pair(emptyList(), emptyList())).first,
                    income = incomeResult.getOrDefault(Pair(emptyList(), emptyList())).first,
                    budgets = budgetsResult.getOrDefault(Pair(emptyList(), emptyList())).first,
                    goals = goalsResult.getOrDefault(emptyList()),
                    accounts = accountsResult.getOrDefault(emptyList()),
                    recentEntries = ledgerResult.getOrDefault(Pair(emptyList(), Pagination(1, 10, 0, false))).first,
                    primaryCurrency = metadataResult.getOrNull()?.currencies?.primary ?: Currency.USD,
                    secondaryCurrency = metadataResult.getOrNull()?.currencies?.selected?.secondary
                )
            } catch (e: Exception) {
                _uiState.value = _uiState.value.copy(
                    isLoading = false,
                    errorMessage = e.message ?: "Failed to load dashboard data"
                )
            }
        }
    }

    fun refresh() {
        loadDashboardData()
    }
}
