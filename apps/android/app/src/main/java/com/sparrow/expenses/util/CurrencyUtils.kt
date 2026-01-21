package com.sparrow.expenses.util

import com.sparrow.expenses.domain.model.Currency
import java.text.DecimalFormat

object CurrencyUtils {
    private val decimalFormat = DecimalFormat("#,##0.00")
    private val wholeNumberFormat = DecimalFormat("#,##0")

    fun formatAmount(amount: Double, currency: Currency, showDecimals: Boolean = true): String {
        val formattedNumber = if (showDecimals) {
            decimalFormat.format(amount)
        } else {
            wholeNumberFormat.format(amount)
        }
        return "${currency.symbol}$formattedNumber"
    }

    fun formatAmountWithSign(amount: Double, currency: Currency, isNegative: Boolean = false): String {
        val sign = if (isNegative) "-" else "+"
        return "$sign${formatAmount(kotlin.math.abs(amount), currency)}"
    }

    fun formatCompactAmount(amount: Double, currency: Currency): String {
        return when {
            amount >= 1_000_000 -> "${currency.symbol}${decimalFormat.format(amount / 1_000_000)}M"
            amount >= 1_000 -> "${currency.symbol}${decimalFormat.format(amount / 1_000)}K"
            else -> formatAmount(amount, currency)
        }
    }
}
