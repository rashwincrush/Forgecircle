package com.forgecircle.core.datastore

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Theme preference for the ForgeCircle app.
 */
enum class ThemeMode {
    LIGHT,
    DARK,
    SYSTEM,
    ;

    companion object {
        fun fromName(name: String?): ThemeMode =
            entries.firstOrNull { it.name.equals(name, ignoreCase = true) } ?: SYSTEM
    }
}

/**
 * Manages session-related preferences persisted via DataStore.
 *
 * Note: The JWT token itself is handled by the Supabase SDK and is NOT
 * stored here. This class only persists lightweight session/UI state for
 * quick restore and personalization.
 */
@Singleton
class SessionDataStore @Inject constructor(
    private val dataStore: DataStore<Preferences>,
) {

    val lastUserId: Flow<String?> = dataStore.data.map { it[KEY_USER_ID] }

    suspend fun setLastUserId(id: String) {
        dataStore.edit { it[KEY_USER_ID] = id }
    }

    val themeMode: Flow<ThemeMode> = dataStore.data.map { prefs ->
        ThemeMode.fromName(prefs[KEY_THEME_MODE])
    }

    suspend fun setThemeMode(mode: ThemeMode) {
        dataStore.edit { it[KEY_THEME_MODE] = mode.name }
    }

    val sidebarCollapsed: Flow<Boolean> = dataStore.data.map { prefs ->
        prefs[KEY_SIDEBAR_COLLAPSED] ?: false
    }

    suspend fun setSidebarCollapsed(collapsed: Boolean) {
        dataStore.edit { it[KEY_SIDEBAR_COLLAPSED] = collapsed }
    }

    val onboardingCompleted: Flow<Boolean> = dataStore.data.map { prefs ->
        prefs[KEY_ONBOARDING_COMPLETED] ?: false
    }

    suspend fun setOnboardingCompleted(completed: Boolean) {
        dataStore.edit { it[KEY_ONBOARDING_COMPLETED] = completed }
    }

    suspend fun clearSession() {
        dataStore.edit { prefs ->
            prefs.remove(KEY_USER_ID)
            prefs.remove(KEY_SIDEBAR_COLLAPSED)
            prefs.remove(KEY_ONBOARDING_COMPLETED)
        }
    }

    companion object {
        private val KEY_USER_ID = stringPreferencesKey("last_user_id")
        private val KEY_THEME_MODE = stringPreferencesKey("theme_mode")
        private val KEY_SIDEBAR_COLLAPSED = booleanPreferencesKey("sidebar_collapsed")
        private val KEY_ONBOARDING_COMPLETED = booleanPreferencesKey("onboarding_completed")
    }
}
