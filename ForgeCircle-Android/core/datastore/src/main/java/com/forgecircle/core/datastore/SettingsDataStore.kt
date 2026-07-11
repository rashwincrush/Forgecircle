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
 * Manages user settings preferences persisted via DataStore.
 */
@Singleton
class SettingsDataStore @Inject constructor(
    private val dataStore: DataStore<Preferences>,
) {

    // --- Notifications ---

    val pushNotificationsEnabled: Flow<Boolean> = dataStore.data.map { prefs ->
        prefs[KEY_PUSH_NOTIFICATIONS] ?: true
    }

    suspend fun setPushNotificationsEnabled(enabled: Boolean) {
        dataStore.edit { it[KEY_PUSH_NOTIFICATIONS] = enabled }
    }

    val emailNotificationsEnabled: Flow<Boolean> = dataStore.data.map { prefs ->
        prefs[KEY_EMAIL_NOTIFICATIONS] ?: true
    }

    suspend fun setEmailNotificationsEnabled(enabled: Boolean) {
        dataStore.edit { it[KEY_EMAIL_NOTIFICATIONS] = enabled }
    }

    // --- Cache ---

    val lastCacheTimestamp: Flow<Long> = dataStore.data.map { prefs ->
        prefs[KEY_LAST_CACHE_TIMESTAMP] ?: 0L
    }

    suspend fun setCacheTimestamp(timestamp: Long) {
        dataStore.edit { it[KEY_LAST_CACHE_TIMESTAMP] = timestamp }
    }

    // --- Language ---

    val language: Flow<String> = dataStore.data.map { prefs ->
        prefs[KEY_LANGUAGE] ?: DEFAULT_LANGUAGE
    }

    suspend fun setLanguage(lang: String) {
        dataStore.edit { it[KEY_LANGUAGE] = lang }
    }

    companion object {
        private val KEY_PUSH_NOTIFICATIONS = booleanPreferencesKey("push_notifications_enabled")
        private val KEY_EMAIL_NOTIFICATIONS = booleanPreferencesKey("email_notifications_enabled")
        private val KEY_LAST_CACHE_TIMESTAMP = longPreferencesKey("last_cache_timestamp")
        private val KEY_LANGUAGE = stringPreferencesKey("language")

        private const val DEFAULT_LANGUAGE = "en"
    }
}
