package com.forgecircle.core.network

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.FlowType
import io.github.jan.supabase.createSupabaseClient
import io.github.jan.supabase.functions.Functions
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.PropertyConversionMethod
import io.github.jan.supabase.realtime.Realtime
import io.github.jan.supabase.serializer.KotlinXSerializer
import io.github.jan.supabase.storage.Storage
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonNamingStrategy
import kotlin.time.Duration.Companion.seconds

/**
 * Factory that creates a fully-configured [SupabaseClient] using the
 * Supabase Kotlin SDK v3.x API.
 *
 * The client installs all five core plugins:
 * - [Auth]       — authentication, session management, deep-link callbacks
 * - [Postgrest]  — database queries via PostgREST
 * - [Realtime]   — realtime WebSocket subscriptions
 * - [Storage]    — file storage
 * - [Functions]  — edge function invocations
 *
 * The deep-link scheme/host match the intent-filter declared in the app
 * module's `AndroidManifest.xml` (`forgecircle://auth-callback`).
 *
 * @param config the [SupabaseConfig] containing URL, key and redirect URL.
 * @return a singleton-quality [SupabaseClient] ready for use.
 */
fun createSupabaseClient(config: SupabaseConfig): SupabaseClient =
    createSupabaseClient(
        supabaseUrl = config.supabaseUrl,
        supabaseKey = config.supabaseKey,
    ) {
        // Map snake_case JSON keys from Supabase to camelCase Kotlin properties
        // automatically across all models, without requiring @SerialName on every field.
        defaultSerializer = KotlinXSerializer(
            Json {
                ignoreUnknownKeys = true
                isLenient = true
                namingStrategy = JsonNamingStrategy.SnakeCase
                encodeDefaults = false
            },
        )

        install(Auth) {
            scheme = "forgecircle"
            host = "auth-callback"
            flowType = FlowType.PKCE
            alwaysAutoRefresh = true
            autoLoadFromStorage = true
        }
        install(Postgrest) {
            // Convert camelCase Kotlin property names to snake_case Postgres columns
            // for both filter/property syntax and data-class serialization.
            propertyConversionMethod = PropertyConversionMethod.CAMEL_CASE_TO_SNAKE_CASE
        }
        install(Realtime)
        install(Storage)
        install(Functions)

        // v3.x: requestTimeout is a Duration property on the builder.
        // Defaults to 10s; bumped to 30s for slower mobile networks.
        requestTimeout = 30.seconds
    }
