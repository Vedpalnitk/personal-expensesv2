package com.sparrow.expenses.data.remote.api

import com.sparrow.expenses.domain.model.*
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

// Auth DTOs
@Serializable
data class LoginRequest(
    val email: String,
    val password: String
)

@Serializable
data class LoginResponse(
    val user: User,
    val token: String? = null
)

@Serializable
data class MeResponse(
    val user: User,
    val activeFolio: Folio? = null,
    val settings: UserSettings? = null
)

@Serializable
data class SetupRequest(
    val email: String,
    val password: String,
    val name: String? = null
)

@Serializable
data class SetupCheckResponse(
    val needsSetup: Boolean
)

// Expense DTOs
@Serializable
data class ExpensesResponse(
    val expenses: List<Expense>,
    val categories: List<String>? = null  // API returns category names as strings
)

@Serializable
data class CreateExpenseRequest(
    val description: String,
    val amount: Double,
    val currency: Currency,
    val date: String,
    val categoryId: String? = null,
    val accountId: String? = null,
    val goalId: String? = null,
    val recurrence: Recurrence = Recurrence.NONE,
    val recurrenceEndDate: String? = null,
    val recurrenceCount: Int? = null
)

@Serializable
data class UpdateExpenseRequest(
    val id: String,
    val description: String? = null,
    val amount: Double? = null,
    val currency: Currency? = null,
    val date: String? = null,
    val categoryId: String? = null,
    val accountId: String? = null,
    val goalId: String? = null,
    val recurrence: Recurrence? = null,
    val recurrenceEndDate: String? = null,
    val recurrenceCount: Int? = null
)

// Income DTOs
@Serializable
data class IncomeResponse(
    @SerialName("incomes") val income: List<Income>,
    val categories: List<TransactionCategory>? = null
)

@Serializable
data class CreateIncomeRequest(
    val description: String,
    val amount: Double,
    val currency: Currency,
    val date: String,
    val categoryId: String? = null,
    val accountId: String? = null,
    val recurrence: Recurrence = Recurrence.NONE
)

@Serializable
data class CreateIncomeResponse(
    val income: Income,
    val incomes: List<Income>
)

// Account DTOs
@Serializable
data class AccountsResponse(
    val accounts: List<UserAccount>
)

@Serializable
data class CreateAccountRequest(
    val name: String,
    val category: AccountCategory,
    val currency: Currency
)

@Serializable
data class TransferRequest(
    val fromAccountId: String,
    val toAccountId: String,
    val amount: Double,
    val description: String? = null,
    val date: String,
    val recurrence: Recurrence? = null,
    val recurrenceEndDate: String? = null,
    val recurrenceCount: Int? = null
)

// Budget DTOs
@Serializable
data class BudgetsResponse(
    val budgets: List<Budget>,
    val categoryGroups: List<CategoryGroup>? = null
)

@Serializable
data class CreateBudgetRequest(
    val categoryGroupId: String,
    val amount: Double,
    val currency: Currency,
    val month: Int,
    val year: Int
)

// Goal DTOs
@Serializable
data class GoalsResponse(
    val goals: List<Goal>
)

@Serializable
data class CreateGoalRequest(
    val name: String,
    val targetAmount: Double,
    val currency: Currency,
    val targetDate: String? = null,
    val notes: String? = null
)

@Serializable
data class UpdateGoalRequest(
    val name: String? = null,
    val targetAmount: Double? = null,
    val currentAmount: Double? = null,
    val targetDate: String? = null,
    val status: GoalStatus? = null,
    val notes: String? = null
)

// Ledger DTOs
@Serializable
data class LedgerResponse(
    val entries: List<LedgerEntry>,
    val pagination: Pagination
)

@Serializable
data class DeleteLedgerRequest(
    val id: String,
    val type: LedgerEntryType
)

// Metadata DTOs
@Serializable
data class MetadataResponse(
    val categories: CategoriesMetadata,
    val categoryGroups: List<CategoryGroup>? = null,
    val accounts: List<UserAccount>,
    val currencies: CurrencySettings
)

@Serializable
data class CategoriesMetadata(
    val expense: List<ExpenseCategory>,
    val income: List<TransactionCategory>
)

// Generic error response
@Serializable
data class ApiErrorResponse(
    val error: String,
    val message: String? = null
)
