package com.sparrow.expenses.data.repository

import com.sparrow.expenses.data.remote.api.CreateExpenseRequest
import com.sparrow.expenses.data.remote.api.DeleteLedgerRequest
import com.sparrow.expenses.data.remote.api.SparrowApiService
import com.sparrow.expenses.data.remote.api.UpdateExpenseRequest
import com.sparrow.expenses.domain.model.Expense
import com.sparrow.expenses.domain.model.LedgerEntryType
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class ExpenseRepository @Inject constructor(
    private val apiService: SparrowApiService
) {
    suspend fun getExpenses(
        startDate: String? = null,
        endDate: String? = null,
        categoryId: String? = null,
        limit: Int? = null
    ): Result<Pair<List<Expense>, List<String>>> {
        return try {
            val response = apiService.getExpenses(startDate, endDate, categoryId, limit)
            Result.success(Pair(response.expenses, response.categories ?: emptyList()))
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun createExpense(request: CreateExpenseRequest): Result<Expense> {
        return try {
            val expense = apiService.createExpense(request)
            Result.success(expense)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun updateExpense(request: UpdateExpenseRequest): Result<Expense> {
        return try {
            val expense = apiService.updateExpense(request)
            Result.success(expense)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun deleteExpense(id: String): Result<Unit> {
        return try {
            apiService.deleteLedgerEntry(DeleteLedgerRequest(id, LedgerEntryType.EXPENSE))
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }
}
