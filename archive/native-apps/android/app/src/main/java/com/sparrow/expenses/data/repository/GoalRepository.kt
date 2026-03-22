package com.sparrow.expenses.data.repository

import com.sparrow.expenses.data.remote.api.CreateGoalRequest
import com.sparrow.expenses.data.remote.api.SparrowApiService
import com.sparrow.expenses.data.remote.api.UpdateGoalRequest
import com.sparrow.expenses.domain.model.Currency
import com.sparrow.expenses.domain.model.Goal
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class GoalRepository @Inject constructor(
    private val apiService: SparrowApiService
) {
    suspend fun getGoals(): Result<List<Goal>> {
        return try {
            val response = apiService.getGoals()
            Result.success(response.goals)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun createGoal(
        name: String,
        targetAmount: Double,
        currency: Currency,
        targetDate: String? = null,
        notes: String? = null
    ): Result<Goal> {
        return try {
            val request = CreateGoalRequest(
                name = name,
                targetAmount = targetAmount,
                currency = currency,
                targetDate = targetDate,
                notes = notes
            )
            val goal = apiService.createGoal(request)
            Result.success(goal)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun createGoal(request: CreateGoalRequest): Result<Goal> {
        return try {
            val goal = apiService.createGoal(request)
            Result.success(goal)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun updateGoal(id: String, request: UpdateGoalRequest): Result<Goal> {
        return try {
            val goal = apiService.updateGoal(id, request)
            Result.success(goal)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun deleteGoal(id: String): Result<Unit> {
        return try {
            apiService.deleteGoal(id)
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }
}
