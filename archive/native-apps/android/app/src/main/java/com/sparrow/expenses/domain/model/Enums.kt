package com.sparrow.expenses.domain.model

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

@Serializable
enum class Currency {
    @SerialName("USD") USD,
    @SerialName("INR") INR,
    @SerialName("EUR") EUR,
    @SerialName("GBP") GBP,
    @SerialName("SGD") SGD;

    val symbol: String
        get() = when (this) {
            USD -> "$"
            INR -> "₹"
            EUR -> "€"
            GBP -> "£"
            SGD -> "S$"
        }

    val displayName: String
        get() = when (this) {
            USD -> "US Dollar"
            INR -> "Indian Rupee"
            EUR -> "Euro"
            GBP -> "British Pound"
            SGD -> "Singapore Dollar"
        }
}

@Serializable
enum class UserRole {
    @SerialName("OWNER") OWNER,
    @SerialName("ADMIN") ADMIN,
    @SerialName("MEMBER") MEMBER
}

@Serializable
enum class FolioRole {
    @SerialName("OWNER") OWNER,
    @SerialName("MEMBER") MEMBER
}

@Serializable
enum class AccountCategory {
    @SerialName("SAVINGS") SAVINGS,
    @SerialName("DEPOSIT") DEPOSIT,
    @SerialName("INVESTMENT") INVESTMENT,
    @SerialName("CREDIT_CARD") CREDIT_CARD;

    val displayName: String
        get() = when (this) {
            SAVINGS -> "Savings"
            DEPOSIT -> "Deposit"
            INVESTMENT -> "Investment"
            CREDIT_CARD -> "Credit Card"
        }
}

@Serializable
enum class Recurrence {
    @SerialName("NONE") NONE,
    @SerialName("WEEKLY") WEEKLY,
    @SerialName("MONTHLY") MONTHLY,
    @SerialName("QUARTERLY") QUARTERLY,
    @SerialName("YEARLY") YEARLY;

    val displayName: String
        get() = when (this) {
            NONE -> "One-time"
            WEEKLY -> "Weekly"
            MONTHLY -> "Monthly"
            QUARTERLY -> "Quarterly"
            YEARLY -> "Yearly"
        }
}

@Serializable
enum class GoalStatus {
    @SerialName("NOT_STARTED") NOT_STARTED,
    @SerialName("IN_PROGRESS") IN_PROGRESS,
    @SerialName("ACHIEVED") ACHIEVED,
    @SerialName("ABANDONED") ABANDONED;

    val displayName: String
        get() = when (this) {
            NOT_STARTED -> "Not Started"
            IN_PROGRESS -> "In Progress"
            ACHIEVED -> "Achieved"
            ABANDONED -> "Abandoned"
        }
}

@Serializable
enum class LedgerEntryType {
    @SerialName("EXPENSE") EXPENSE,
    @SerialName("INCOME") INCOME,
    @SerialName("INVESTMENT") INVESTMENT,
    @SerialName("TRANSFER") TRANSFER
}

@Serializable
enum class TransactionType {
    @SerialName("DEBIT") DEBIT,
    @SerialName("CREDIT") CREDIT,
    @SerialName("TRANSFER_OUT") TRANSFER_OUT,
    @SerialName("TRANSFER_IN") TRANSFER_IN
}

@Serializable
enum class CategoryType {
    @SerialName("INCOME") INCOME,
    @SerialName("EXPENSE") EXPENSE
}
