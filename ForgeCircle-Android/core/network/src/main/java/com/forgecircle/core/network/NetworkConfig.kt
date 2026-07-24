package com.forgecircle.core.network

/**
 * Configuration required to initialise the Supabase Kotlin SDK client.
 *
 * The app module is responsible for providing concrete values (typically via
 * BuildConfig fields backed by local.properties / Gradle secrets). This data
 * class is never hard-coded with the anon key — the key is injected at runtime
 * through [com.forgecircle.core.common.config.SupabaseConfigProvider].
 *
 * @property supabaseUrl  The full Supabase project URL, e.g.
 *                       `https://<project-ref>.supabase.co`.
 * @property supabaseKey  The Supabase anon/publishable key. Injected — never
 *                       committed to source.
 * @property redirectUrl  Deep-link redirect URL used by the Auth plugin for
 *                       OAuth and OTP verification callbacks.
 */
data class SupabaseConfig(
    val supabaseUrl: String,
    val supabaseKey: String,
    val redirectUrl: String = "forgecircle://auth-callback",
)
