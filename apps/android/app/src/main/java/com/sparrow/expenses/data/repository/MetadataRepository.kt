package com.sparrow.expenses.data.repository

import com.sparrow.expenses.data.remote.api.MetadataResponse
import com.sparrow.expenses.data.remote.api.SparrowApiService
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class MetadataRepository @Inject constructor(
    private val apiService: SparrowApiService
) {
    suspend fun getMetadata(): Result<MetadataResponse> {
        return try {
            val response = apiService.getMetadata()
            Result.success(response)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }
}
