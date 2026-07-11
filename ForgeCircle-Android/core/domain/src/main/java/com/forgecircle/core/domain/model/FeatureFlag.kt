package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * Feature flag model. Maps to the `feature_flags` table in Supabase.
 *
 * Used to remotely toggle functionality per-user or globally.
 */
@Serializable
data class FeatureFlag(
    val key: String,
    val isEnabled: Boolean,
    val description: String? = null,
)
