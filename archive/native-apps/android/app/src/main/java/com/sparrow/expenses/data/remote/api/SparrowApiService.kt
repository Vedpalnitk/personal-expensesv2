package com.sparrow.expenses.data.remote.api

import com.sparrow.expenses.domain.model.Expense
import com.sparrow.expenses.domain.model.Goal
import com.sparrow.expenses.domain.model.Income
import retrofit2.http.*

interface SparrowApiService {

    // Auth endpoints
    @POST("auth/login")
    suspend fun login(@Body request: LoginRequest): LoginResponse

    @GET("auth/me")
    suspend fun me(): MeResponse

    @POST("auth/logout")
    suspend fun logout()

    @GET("auth/setup")
    suspend fun checkSetup(): SetupCheckResponse

    @POST("auth/setup")
    suspend fun setup(@Body request: SetupRequest): LoginResponse

    // Expenses endpoints
    @GET("expenses")
    suspend fun getExpenses(
        @Query("startDate") startDate: String? = null,
        @Query("endDate") endDate: String? = null,
        @Query("categoryId") categoryId: String? = null,
        @Query("limit") limit: Int? = null
    ): ExpensesResponse

    @POST("expenses")
    suspend fun createExpense(@Body request: CreateExpenseRequest): Expense

    @PATCH("expenses")
    suspend fun updateExpense(@Body request: UpdateExpenseRequest): Expense

    // Income endpoints
    @GET("income")
    suspend fun getIncome(
        @Query("startDate") startDate: String? = null,
        @Query("endDate") endDate: String? = null
    ): IncomeResponse

    @POST("income")
    suspend fun createIncome(@Body request: CreateIncomeRequest): CreateIncomeResponse

    @HTTP(method = "DELETE", path = "income", hasBody = true)
    suspend fun deleteIncome(@Body body: Map<String, String>)

    // Accounts endpoints
    @GET("accounts")
    suspend fun getAccounts(): AccountsResponse

    @POST("accounts")
    suspend fun createAccount(@Body request: CreateAccountRequest)

    @HTTP(method = "DELETE", path = "accounts", hasBody = true)
    suspend fun deleteAccount(@Body body: Map<String, String>)

    @POST("transfers")
    suspend fun createTransfer(@Body request: TransferRequest)

    // Budgets endpoints
    @GET("budgets")
    suspend fun getBudgets(
        @Query("month") month: String? = null,
        @Query("currency") currency: String? = null
    ): BudgetsResponse

    @POST("budgets")
    suspend fun createBudget(@Body request: CreateBudgetRequest)

    @HTTP(method = "DELETE", path = "budgets", hasBody = true)
    suspend fun deleteBudget(@Body body: Map<String, String>)

    // Goals endpoints
    @GET("goals")
    suspend fun getGoals(): GoalsResponse

    @POST("goals")
    suspend fun createGoal(@Body request: CreateGoalRequest): Goal

    @PUT("goals/{id}")
    suspend fun updateGoal(@Path("id") id: String, @Body request: UpdateGoalRequest): Goal

    @DELETE("goals/{id}")
    suspend fun deleteGoal(@Path("id") id: String)

    // Ledger endpoints
    @GET("ledger")
    suspend fun getLedger(
        @Query("page") page: Int? = null,
        @Query("pageSize") pageSize: Int? = null,
        @Query("type") type: String? = null,
        @Query("startDate") startDate: String? = null,
        @Query("endDate") endDate: String? = null
    ): LedgerResponse

    @HTTP(method = "DELETE", path = "ledger", hasBody = true)
    suspend fun deleteLedgerEntry(@Body request: DeleteLedgerRequest)

    // Metadata endpoints
    @GET("metadata")
    suspend fun getMetadata(): MetadataResponse
}
