package com.sparrow.expenses.domain.model

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

@Serializable
data class User(
    val id: String,
    val email: String,
    val name: String? = null,
    val avatarUrl: String? = null,
    val role: UserRole? = null,
    val isAdmin: Boolean? = null,
    val createdAt: String? = null
)

@Serializable
data class Folio(
    @SerialName("folioId") val id: String,
    @SerialName("folioName") val name: String,
    val role: FolioRole
)

@Serializable
data class ExpenseCategory(
    val id: String,
    val name: String,
    val kind: CategoryType? = null,
    val slug: String? = null,
    val isSystem: Boolean? = null,
    val isActive: Boolean? = null
)

@Serializable
data class TransactionCategory(
    val id: String,
    val name: String,
    val kind: CategoryType,
    val slug: String? = null,
    val isSystem: Boolean? = null,
    val isActive: Boolean? = null
)

@Serializable
data class CategoryGroup(
    val id: String,
    val name: String
)

@Serializable
data class Expense(
    val id: String,
    val description: String,
    val amount: Double,
    val currency: Currency? = null,
    val date: String,
    val category: String? = null,  // API returns category name as string
    val accountId: String? = null,
    val accountName: String? = null,
    val goal: String? = null,  // API returns goal name as string
    val notes: String? = null,
    val recurrence: Recurrence = Recurrence.NONE,
    val recurrenceEndDate: String? = null,
    val recurrenceCount: Int? = null,
    val attachment: AttachmentInfo? = null
)

@Serializable
data class AttachmentInfo(
    val key: String,
    val url: String
)

@Serializable
data class Income(
    val id: String,
    val description: String,
    val amount: Double,
    val currency: Currency,
    val receivedDate: String,
    val categoryId: String? = null,
    val categoryName: String? = null,
    val categorySlug: String? = null,
    val accountId: String? = null,
    val accountName: String? = null,
    val accountCategory: AccountCategory? = null,
    val recurrence: Recurrence = Recurrence.NONE,
    val notes: String? = null,
    val recurrenceEndDate: String? = null,
    val recurrenceCount: Int? = null
) {
    // Helper property for backward compatibility
    val date: String get() = receivedDate
}

@Serializable
data class UserAccount(
    val id: String,
    val name: String,
    val category: AccountCategory,
    val currency: Currency,
    val balance: Double? = null,
    val recentTransactions: List<AccountTransaction>? = null
)

@Serializable
data class AccountTransaction(
    val id: String,
    val type: TransactionType,
    val amount: Double,
    val description: String? = null,
    val date: String,
    val balanceAfter: Double? = null
)

@Serializable
data class Budget(
    val id: String,
    val categoryGroupId: String,
    val categoryGroupName: String,
    val amount: Double,
    val currency: Currency,
    val month: Int,
    val year: Int,
    val spent: Double? = null
)

@Serializable
data class Goal(
    val id: String,
    val name: String,
    val targetAmount: Double,
    val currentAmount: Double,
    val currency: Currency,
    val targetDate: String? = null,
    val status: GoalStatus,
    val notes: String? = null,
    val createdAt: String
) {
    val progress: Double
        get() = if (targetAmount > 0) (currentAmount / targetAmount).coerceIn(0.0, 1.0) else 0.0
}

@Serializable
data class LedgerEntry(
    val id: String,
    val type: LedgerEntryType,
    val description: String,
    val amount: Double,
    val currency: Currency,
    val date: String,
    val categoryName: String? = null,
    val accountName: String? = null,
    val expenseId: String? = null,
    val incomeId: String? = null,
    val investmentId: String? = null,
    val transferId: String? = null
)

@Serializable
data class Pagination(
    val page: Int,
    val pageSize: Int,
    val total: Int,
    val hasMore: Boolean
)

@Serializable
data class CurrencySettings(
    val available: List<Currency> = emptyList(),
    val selected: SelectedCurrencies = SelectedCurrencies()
) {
    val primary: Currency get() = selected.primary
}

@Serializable
data class SelectedCurrencies(
    val primary: Currency = Currency.USD,
    val secondary: Currency? = null
)

@Serializable
data class UserSettings(
    val primaryCurrency: Currency,
    val secondaryCurrency: Currency? = null
)
