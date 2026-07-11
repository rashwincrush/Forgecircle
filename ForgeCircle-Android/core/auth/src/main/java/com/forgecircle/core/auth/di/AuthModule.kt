package com.forgecircle.core.auth.di

import com.forgecircle.core.auth.FeatureFlagManager
import com.forgecircle.core.auth.SessionManager
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import javax.inject.Singleton

/**
 * Hilt DI module providing auth-related singletons.
 *
 * [Auth] and [Postgrest] are supplied by the network module's DI.
 */
@Module
@InstallIn(SingletonComponent::class)
object AuthModule {

    @Provides
    @Singleton
    fun provideFeatureFlagManager(postgrest: Postgrest): FeatureFlagManager =
        FeatureFlagManager(postgrest)

    @Provides
    @Singleton
    fun provideSessionManager(
        auth: Auth,
        postgrest: Postgrest,
        flagManager: FeatureFlagManager,
    ): SessionManager = SessionManager(auth, postgrest, flagManager)
}
