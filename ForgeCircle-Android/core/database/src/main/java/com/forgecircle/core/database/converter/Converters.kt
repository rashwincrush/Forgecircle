package com.forgecircle.core.database.converter

import androidx.room.TypeConverter
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.MapSerializer
import kotlinx.serialization.builtins.serializer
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

    private val listSerializer = ListSerializer(String.serializer())
    private val mapSerializer = MapSerializer(String.serializer(), String.serializer())

    @TypeConverter
    fun fromStringList(value: List<String>?): String? =
        value?.let { json.encodeToString(listSerializer, it) }

    @TypeConverter
    fun toStringList(value: String?): List<String>? =
        value?.takeIf { it.isNotBlank() }?.let { json.decodeFromString(listSerializer, it) }

    @TypeConverter
    fun fromStringMap(value: Map<String, String>?): String? =
        value?.let { json.encodeToString(mapSerializer, it) }

    @TypeConverter
    fun toStringMap(value: String?): Map<String, String>? =
        value?.takeIf { it.isNotBlank() }?.let { json.decodeFromString(mapSerializer, it) }
}
