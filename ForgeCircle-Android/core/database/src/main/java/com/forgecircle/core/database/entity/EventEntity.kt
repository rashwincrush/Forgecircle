package com.forgecircle.core.database.entity

import androidx.room.ColumnInfo
import androidx.room.Entity
import androidx.room.PrimaryKey

/**
 * Cached representation of an event for offline access.
 */
@Entity(tableName = "events")
data class EventEntity(
    @PrimaryKey
    @ColumnInfo(name = "id")
    val id: String,
    @ColumnInfo(name = "title")
    val title: String,
    @ColumnInfo(name = "event_date")
    val eventDate: Long,
    @ColumnInfo(name = "location")
    val location: String?,
    @ColumnInfo(name = "is_virtual")
    val isVirtual: Boolean,
    @ColumnInfo(name = "cached_at")
    val cachedAt: Long,
)
