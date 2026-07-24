package com.forgecircle.core.auth.di

import com.forgecircle.core.auth.AuthRepositoryImpl
import com.forgecircle.core.domain.repository.AuthRepository
import dagger.Binds
import dagger.Module
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

/**
 * Hilt module binding [AuthRepository] to its [AuthRepositoryImpl] implementation.
 */
@Module
@InstallIn(SingletonComponent::class)
abstract class AuthRepositoryBindingModule {

    @Binds
    @Singleton
    abstract fun bindAuthRepository(impl: AuthRepositoryImpl): AuthRepository
}
