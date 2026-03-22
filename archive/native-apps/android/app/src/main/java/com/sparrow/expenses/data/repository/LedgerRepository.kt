package com.sparrow.expenses.data.repository

import com.sparrow.expenses.data.remote.api.DeleteLedgerRequest
import com.sparrow.expenses.data.remote.api.SparrowApiService
import com.sparrow.expenses.domain.model.LedgerEntry
import com.sparrow.expenses.domain.model.LedgerEntryType
import com.sparrow.expenses.domain.model.Pagination
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class LedgerRepository @Inject constructor(
    private val apiService: SparrowApiService
) {
    suspend fun getLedger(
        page: Int? = null,
        pageSize: Int? = null,
        type: String? = null,
        startDate: String? = null,
        endDate: String? = null
    ): Result<Pair<List<LedgerEntry>, Pagination>> {
        return try {
            val response = apiService.getLedger(page, pageSize, type, startDate, endDate)
            Result.success(Pair(response.entries, response.pagination))
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun deleteEntry(id: String, type: LedgerEntryType): Result<Unit> {
        return try {
            apiService.deleteLedgerEntry(DeleteLedgerRequest(id, type))
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }
}
