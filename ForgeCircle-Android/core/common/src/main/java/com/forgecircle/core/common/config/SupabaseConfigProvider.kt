package com.forgecircle.core.common.config

/**
 * Provides Supabase connection configuration.
 *
 * The anon key is injected at build time via BuildConfig in the app module
 * and supplied through a Hilt module (see [com.forgecircle.app.di.AppConfigModule]).
 */
interface SupabaseConfigProvider {
    val url: String
    val key: String
}
