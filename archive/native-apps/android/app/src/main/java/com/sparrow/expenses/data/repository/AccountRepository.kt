package com.sparrow.expenses.data.repository

import com.sparrow.expenses.data.remote.api.CreateAccountRequest
import com.sparrow.expenses.data.remote.api.SparrowApiService
import com.sparrow.expenses.data.remote.api.TransferRequest
import com.sparrow.expenses.domain.model.UserAccount
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class AccountRepository @Inject constructor(
    private val apiService: SparrowApiService
) {
    suspend fun getAccounts(): Result<List<UserAccount>> {
        return try {
            val response = apiService.getAccounts()
            Result.success(response.accounts)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun createAccount(request: CreateAccountRequest): Result<Unit> {
        return try {
            apiService.createAccount(request)
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun deleteAccount(id: String): Result<Unit> {
        return try {
            apiService.deleteAccount(mapOf("id" to id))
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun createTransfer(request: TransferRequest): Result<Unit> {
        return try {
            apiService.createTransfer(request)
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }
}
