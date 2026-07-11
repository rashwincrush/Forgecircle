package com.forgecircle.core.database.entity

import androidx.room.ColumnInfo
import androidx.room.Entity
import androidx.room.PrimaryKey

/**
 * Cached representation of a remote feature flag for offline evaluation.
 */
@Entity(tableName = "feature_flags")
data class FeatureFlagEntity(
    @PrimaryKey
    @ColumnInfo(name = "key")
    val key: String,
    @ColumnInfo(name = "is_enabled")
    val isEnabled: Boolean,
    @ColumnInfo(name = "cached_at")
    val cachedAt: Long,
)
