package com.sparrow.expenses.data.repository

import com.sparrow.expenses.data.remote.api.CreateBudgetRequest
import com.sparrow.expenses.data.remote.api.SparrowApiService
import com.sparrow.expenses.domain.model.Budget
import com.sparrow.expenses.domain.model.CategoryGroup
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class BudgetRepository @Inject constructor(
    private val apiService: SparrowApiService
) {
    suspend fun getBudgets(
        month: String? = null,
        currency: String? = null
    ): Result<Pair<List<Budget>, List<CategoryGroup>>> {
        return try {
            val response = apiService.getBudgets(month, currency)
            Result.success(Pair(response.budgets, response.categoryGroups ?: emptyList()))
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun createBudget(request: CreateBudgetRequest): Result<Unit> {
        return try {
            apiService.createBudget(request)
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun deleteBudget(id: String): Result<Unit> {
        return try {
            apiService.deleteBudget(mapOf("id" to id))
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }
}
