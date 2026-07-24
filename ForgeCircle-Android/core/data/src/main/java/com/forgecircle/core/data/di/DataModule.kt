package com.forgecircle.core.data.di

import com.forgecircle.core.data.repository.DirectoryRepositoryImpl
import com.forgecircle.core.data.repository.EventRepositoryImpl
import com.forgecircle.core.data.repository.GroupRepositoryImpl
import com.forgecircle.core.data.repository.JobRepositoryImpl
import com.forgecircle.core.data.repository.ProfileRepositoryImpl
import com.forgecircle.core.domain.repository.DirectoryRepository
import com.forgecircle.core.domain.repository.EventRepository
import com.forgecircle.core.domain.repository.GroupRepository
import com.forgecircle.core.domain.repository.JobRepository
import com.forgecircle.core.domain.repository.ProfileRepository
import dagger.Binds
import dagger.Module
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

/**
 * Hilt module that binds domain repository interfaces to their data-layer
 * implementations.
 */
@Module
@InstallIn(SingletonComponent::class)
abstract class DataModule {

    @Binds
    @Singleton
    abstract fun bindProfileRepository(impl: ProfileRepositoryImpl): ProfileRepository

    @Binds
    @Singleton
    abstract fun bindDirectoryRepository(impl: DirectoryRepositoryImpl): DirectoryRepository

    @Binds
    @Singleton
    abstract fun bindJobRepository(impl: JobRepositoryImpl): JobRepository

    @Binds
    @Singleton
    abstract fun bindEventRepository(impl: EventRepositoryImpl): EventRepository

    @Binds
    @Singleton
    abstract fun bindGroupRepository(impl: GroupRepositoryImpl): GroupRepository
}
