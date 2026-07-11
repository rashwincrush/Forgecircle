package com.forgecircle.core.auth

import io.github.jan.supabase.postgrest.Postgrest
import javax.inject.Inject
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.map
import timber.log.Timber

/**
 * Manages feature flags stored in the Supabase `feature_flags` table.
 *
 * Flags are loaded once at startup and cached in a [StateFlow] so that
 * the UI can observe individual flags reactively. The expected table
 * schema is:
 *
 * ```
 * feature_flags (
 *   key        text primary key,
 *   enabled    boolean not null default false
 * )
 * ```
 */
class FeatureFlagManager @Inject constructor(
    private val postgrest: Postgrest,
) {

    private val flags = MutableStateFlow<Map<String, Boolean>>(emptyMap())

    /** The complete flag map as a [StateFlow]. */
    val flagState: StateFlow<Map<String, Boolean>> = flags.asStateFlow()

    /**
     * Fetches all feature flags from Supabase and updates [flagState].
     *
     * Safe to call repeatedly; overwrites the previous cache.
     */
    suspend fun loadFlags() {
        runCatching {
            postgrest.from("feature_flags")
                .select()
                .decodeList<FeatureFlagRow>()
        }
            .onSuccess { rows ->
                flags.value = rows.associate { it.key to it.enabled }
                Timber.d("Loaded ${rows.size} feature flags")
            }
            .onFailure { error ->
                Timber.e(error, "Failed to load feature flags")
            }
    }

    /**
     * Returns `true` if the flag [key] is enabled.
     * Flags that are not present in the cache default to `false`.
     */
    fun isEnabled(key: String): Boolean = flags.value[key] ?: false

    /**
     * Observes a single flag as a [Flow] of booleans.
     * Emits the current value immediately and on every change.
     */
    fun observeFlag(key: String): Flow<Boolean> =
        flags.map { it[key] ?: false }

    /** Row representation of the `feature_flags` table. */
    @kotlinx.serialization.Serializable
    data class FeatureFlagRow(
        val key: String,
        val enabled: Boolean,
    )
}
