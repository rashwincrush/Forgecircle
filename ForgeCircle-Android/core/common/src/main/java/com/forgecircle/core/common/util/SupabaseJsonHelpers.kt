package com.forgecircle.core.common.util

import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonPrimitive

/**
 * Converts a camelCase string to snake_case.
 *
 * Used when building PostgREST/Supabase request bodies or column names from
 * Kotlin property names so the JSON keys match Postgres `snake_case` columns.
 */
fun String.camelToSnakeCase(): String {
    return replace(Regex("([a-z0-9])([A-Z])"), "$1_$2").lowercase()
}

/**
 * Converts an arbitrary Kotlin value into a [JsonElement] suitable for
 * PostgREST request bodies.
 */
fun Any?.toJsonElement(): JsonElement = when (this) {
    null -> JsonNull
    is JsonElement -> this
    is String -> JsonPrimitive(this)
    is Number -> JsonPrimitive(this)
    is Boolean -> JsonPrimitive(this)
    is Char -> JsonPrimitive(this.toString())
    is List<*> -> JsonArray(map { it.toJsonElement() })
    is Set<*> -> JsonArray(map { it.toJsonElement() })
    else -> JsonPrimitive(toString())
}
