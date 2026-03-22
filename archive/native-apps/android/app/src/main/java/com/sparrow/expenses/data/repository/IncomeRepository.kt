package com.sparrow.expenses.data.repository

import com.sparrow.expenses.data.remote.api.CreateIncomeRequest
import com.sparrow.expenses.data.remote.api.SparrowApiService
import com.sparrow.expenses.domain.model.Currency
import com.sparrow.expenses.domain.model.Income
import com.sparrow.expenses.domain.model.Recurrence
import com.sparrow.expenses.domain.model.TransactionCategory
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class IncomeRepository @Inject constructor(
    private val apiService: SparrowApiService
) {
    suspend fun getIncome(
        startDate: String? = null,
        endDate: String? = null
    ): Result<Pair<List<Income>, List<TransactionCategory>>> {
        return try {
            val response = apiService.getIncome(startDate, endDate)
            Result.success(Pair(response.income, response.categories ?: emptyList()))
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun createIncome(
        description: String,
        amount: Double,
        currency: Currency,
        date: String,
        categoryId: String? = null,
        accountId: String? = null,
        recurrence: Recurrence = Recurrence.NONE
    ): Result<Income> {
        return try {
            val request = CreateIncomeRequest(
                description = description,
                amount = amount,
                currency = currency,
                date = date,
                categoryId = categoryId,
                accountId = accountId,
                recurrence = recurrence
            )
            val response = apiService.createIncome(request)
            Result.success(response.income)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun createIncome(request: CreateIncomeRequest): Result<Income> {
        return try {
            val response = apiService.createIncome(request)
            Result.success(response.income)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun deleteIncome(id: String): Result<Unit> {
        return try {
            apiService.deleteIncome(mapOf("id" to id))
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }
}
