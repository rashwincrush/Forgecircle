package com.forgecircle.core.network.di

import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.auth
import io.github.jan.supabase.functions.Functions
import io.github.jan.supabase.functions.functions
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.postgrest
import io.github.jan.supabase.realtime.Realtime
import io.github.jan.supabase.realtime.realtime
import io.github.jan.supabase.storage.Storage
import io.github.jan.supabase.storage.storage
import com.forgecircle.core.common.config.SupabaseConfigProvider
import com.forgecircle.core.network.SupabaseConfig
import com.forgecircle.core.network.createSupabaseClient
import javax.inject.Singleton

/**
 * Hilt DI module that provides the Supabase client and all installed plugin
 * singletons for the entire app graph.
 *
 * The app module must bind a [SupabaseConfigProvider] implementation (typically
 * in its own DI module) that supplies the Supabase URL and anon key from
 * BuildConfig or a secrets provider.
 */
@Module
@InstallIn(SingletonComponent::class)
object NetworkModule {

    @Provides
    @Singleton
    fun provideSupabaseClient(configProvider: SupabaseConfigProvider): SupabaseClient =
        createSupabaseClient(
            SupabaseConfig(
                supabaseUrl = configProvider.url,
                supabaseKey = configProvider.key,
            ),
        )

    @Provides
    @Singleton
    fun provideAuth(client: SupabaseClient): Auth = client.auth

    @Provides
    @Singleton
    fun providePostgrest(client: SupabaseClient): Postgrest = client.postgrest

    @Provides
    @Singleton
    fun provideRealtime(client: SupabaseClient): Realtime = client.realtime

    @Provides
    @Singleton
    fun provideStorage(client: SupabaseClient): Storage = client.storage

    @Provides
    @Singleton
    fun provideFunctions(client: SupabaseClient): Functions = client.functions
}
