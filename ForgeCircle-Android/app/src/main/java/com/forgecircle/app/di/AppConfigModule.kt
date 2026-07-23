package com.forgecircle.app.di

import com.forgecircle.app.BuildConfig
import com.forgecircle.core.common.config.SupabaseConfigProvider
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
object AppConfigModule {

    @Provides
    @Singleton
    fun provideSupabaseConfigProvider(): SupabaseConfigProvider = object : SupabaseConfigProvider {
        override val url: String = BuildConfig.SUPABASE_URL
            ?: error("SUPABASE_URL not configured in BuildConfig — check local.properties or environment")
        override val key: String = BuildConfig.SUPABASE_ANON_KEY
            ?: error("SUPABASE_ANON_KEY not configured in BuildConfig — check local.properties or environment")
    }
}
