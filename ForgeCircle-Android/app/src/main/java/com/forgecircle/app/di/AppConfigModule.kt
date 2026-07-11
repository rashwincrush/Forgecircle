package com.forgecircle.app.di

import com.forgecircle.core.common.config.SupabaseConfigProvider
import com.forgecircle.core.common.constants.AppConstants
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
        override val url: String = AppConstants.SUPABASE_URL
        override val key: String = BuildConfig.SUPABASE_ANON_KEY
    }
}
