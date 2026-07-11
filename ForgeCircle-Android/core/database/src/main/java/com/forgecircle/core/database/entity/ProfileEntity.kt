package com.forgecircle.core.database.entity

import androidx.room.ColumnInfo
import androidx.room.Entity
import androidx.room.PrimaryKey

/**
 * Cached representation of a user profile for offline access.
 */
@Entity(tableName = "profiles")
data class ProfileEntity(
    @PrimaryKey
    @ColumnInfo(name = "id")
    val id: String,
    @ColumnInfo(name = "email")
    val email: String,
    @ColumnInfo(name = "full_name")
    val fullName: String,
    @ColumnInfo(name = "avatar_url")
    val avatarUrl: String?,
    @ColumnInfo(name = "role")
    val role: String,
    @ColumnInfo(name = "headline")
    val headline: String?,
    @ColumnInfo(name = "graduation_year")
    val graduationYear: Int?,
    @ColumnInfo(name = "approval_status")
    val approvalStatus: String,
    @ColumnInfo(name = "is_blocked")
    val isBlocked: Boolean,
    @ColumnInfo(name = "is_read_only")
    val isReadOnly: Boolean,
    @ColumnInfo(name = "cached_at")
    val cachedAt: Long,
)
