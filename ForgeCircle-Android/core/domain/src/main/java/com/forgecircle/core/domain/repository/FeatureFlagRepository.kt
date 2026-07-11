package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.FeatureFlag
import kotlinx.coroutines.flow.Flow

/**
 * Repository for feature flags (remote configuration).
 */
interface FeatureFlagRepository {

    /**
     * Get all feature flags as a reactive stream.
     */
    fun getFlags(): Flow<List<FeatureFlag>>

    /**
     * Check whether a specific feature flag is enabled.
     * @param key The flag key.
     * @param default Fallback value if the flag is not found.
     */
    suspend fun isFlagEnabled(key: String, default: Boolean = false): Boolean
}
