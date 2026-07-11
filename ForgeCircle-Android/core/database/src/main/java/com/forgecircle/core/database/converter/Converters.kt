package com.forgecircle.core.database.converter

import androidx.room.TypeConverter
import kotlinx.serialization.json.Json

/**
 * Room type converters for complex types stored in the cache.
 *
 * Uses kotlinx.serialization to persist [List] types as JSON strings.
 */
class Converters {

    private val json = Json {
        ignoreUnknownKeys = true
        encodeDefaults = true
    }

    @TypeConverter
    fun fromStringList(value: List<String>?): String? =
        value?.let { json.encodeToString(it) }

    @TypeConverter
    fun toStringList(value: String?): List<String>? =
        value?.takeIf { it.isNotBlank() }?.let { json.decodeFromString(it) }

    @TypeConverter
    fun fromStringMap(value: Map<String, String>?): String? =
        value?.let { json.encodeToString(it) }

    @TypeConverter
    fun toStringMap(value: String?): Map<String, String>? =
        value?.takeIf { it.isNotBlank() }?.let { json.decodeFromString(it) }
}
