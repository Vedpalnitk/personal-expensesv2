package com.sparrow.expenses.data.repository

import com.sparrow.expenses.data.local.AuthTokenManager
import com.sparrow.expenses.data.remote.api.LoginRequest
import com.sparrow.expenses.data.remote.api.MeResponse
import com.sparrow.expenses.data.remote.api.SparrowApiService
import com.sparrow.expenses.domain.model.Folio
import com.sparrow.expenses.domain.model.User
import com.sparrow.expenses.domain.model.UserSettings
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class AuthRepository @Inject constructor(
    private val apiService: SparrowApiService,
    private val authTokenManager: AuthTokenManager
) {
    private val _currentUser = MutableStateFlow<User?>(null)
    val currentUser: StateFlow<User?> = _currentUser.asStateFlow()

    private val _activeFolio = MutableStateFlow<Folio?>(null)
    val activeFolio: StateFlow<Folio?> = _activeFolio.asStateFlow()

    private val _userSettings = MutableStateFlow<UserSettings?>(null)
    val userSettings: StateFlow<UserSettings?> = _userSettings.asStateFlow()

    private val _isAuthenticated = MutableStateFlow(false)
    val isAuthenticated: StateFlow<Boolean> = _isAuthenticated.asStateFlow()

    suspend fun login(email: String, password: String): Result<User> {
        return try {
            val response = apiService.login(LoginRequest(email, password))
            response.token?.let { authTokenManager.token = it }
            _currentUser.value = response.user
            _isAuthenticated.value = true
            Result.success(response.user)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun validateSession(): Result<MeResponse> {
        return try {
            if (!authTokenManager.hasToken()) {
                return Result.failure(Exception("No token found"))
            }
            val response = apiService.me()
            _currentUser.value = response.user
            _activeFolio.value = response.activeFolio
            _userSettings.value = response.settings
            _isAuthenticated.value = true
            Result.success(response)
        } catch (e: Exception) {
            clearSession()
            Result.failure(e)
        }
    }

    suspend fun logout() {
        try {
            apiService.logout()
        } catch (_: Exception) {
            // Ignore logout errors
        } finally {
            clearSession()
        }
    }

    fun clearSession() {
        authTokenManager.clearToken()
        _currentUser.value = null
        _activeFolio.value = null
        _userSettings.value = null
        _isAuthenticated.value = false
    }

    fun hasToken(): Boolean = authTokenManager.hasToken()
}
