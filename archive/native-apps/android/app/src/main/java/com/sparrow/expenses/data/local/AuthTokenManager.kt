package com.sparrow.expenses.data.local

import android.content.Context
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey
import dagger.hilt.android.qualifiers.ApplicationContext
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class AuthTokenManager @Inject constructor(
    @ApplicationContext private val context: Context
) {
    private val masterKey = MasterKey.Builder(context)
        .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
        .build()

    private val sharedPreferences = EncryptedSharedPreferences.create(
        context,
        PREFS_NAME,
        masterKey,
        EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
        EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM
    )

    var token: String?
        get() = sharedPreferences.getString(KEY_TOKEN, null)
        set(value) {
            sharedPreferences.edit().apply {
                if (value != null) {
                    putString(KEY_TOKEN, value)
                } else {
                    remove(KEY_TOKEN)
                }
            }.apply()
        }

    fun hasToken(): Boolean = token != null

    fun clearToken() {
        token = null
    }

    companion object {
        private const val PREFS_NAME = "sparrow_secure_prefs"
        private const val KEY_TOKEN = "sparrow_session_token"
    }
}
