package com.forgecircle.core.network

/**
 * Configuration required to initialise the Supabase Kotlin SDK client.
 *
 * The app module is responsible for providing concrete values (typically via
 * BuildConfig fields backed by local.properties / Gradle secrets). This data
 * class is never hard-coded with the anon key — the key is injected at runtime
 * through [SupabaseConfigProvider].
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

/**
 * Abstraction that allows the `core:network` module to obtain Supabase
 * credentials without knowing how the app module stores them (BuildConfig,
 * secrets.gradle, remote config, etc.).
 *
 * The app module provides a Hilt-bound implementation of this interface.
 * This interface lives in `core:network` so the module is self-contained;
 * once `core:common` is built it can be relocated there and the import in
 * [com.forgecircle.core.network.di.NetworkModule] updated accordingly.
 */
interface SupabaseConfigProvider {
    /** The Supabase project URL. */
    val url: String

    /** The Supabase anon/publishable key. */
    val key: String
}
