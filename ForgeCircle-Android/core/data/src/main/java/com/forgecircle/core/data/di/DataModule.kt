package com.forgecircle.core.data.di

import com.forgecircle.core.data.repository.AdminRepositoryImpl
import com.forgecircle.core.data.repository.AlumniGivingRepositoryImpl
import com.forgecircle.core.data.repository.CompanyRepositoryImpl
import com.forgecircle.core.data.repository.DirectoryRepositoryImpl
import com.forgecircle.core.data.repository.EventRepositoryImpl
import com.forgecircle.core.data.repository.FeatureFlagRepositoryImpl
import com.forgecircle.core.data.repository.GroupRepositoryImpl
import com.forgecircle.core.data.repository.JobRepositoryImpl
import com.forgecircle.core.data.repository.LanguageRepositoryImpl
import com.forgecircle.core.data.repository.MentorshipRepositoryImpl
import com.forgecircle.core.data.repository.MessageRepositoryImpl
import com.forgecircle.core.data.repository.NewsRepositoryImpl
import com.forgecircle.core.data.repository.NotificationRepositoryImpl
import com.forgecircle.core.data.repository.PlacementRepositoryImpl
import com.forgecircle.core.data.repository.ProfileRepositoryImpl
import com.forgecircle.core.data.repository.SupportRepositoryImpl
import com.forgecircle.core.domain.repository.AdminRepository
import com.forgecircle.core.domain.repository.AlumniGivingRepository
import com.forgecircle.core.domain.repository.CompanyRepository
import com.forgecircle.core.domain.repository.DirectoryRepository
import com.forgecircle.core.domain.repository.EventRepository
import com.forgecircle.core.domain.repository.FeatureFlagRepository
import com.forgecircle.core.domain.repository.GroupRepository
import com.forgecircle.core.domain.repository.JobRepository
import com.forgecircle.core.domain.repository.LanguageRepository
import com.forgecircle.core.domain.repository.MentorshipRepository
import com.forgecircle.core.domain.repository.MessageRepository
import com.forgecircle.core.domain.repository.NewsRepository
import com.forgecircle.core.domain.repository.NotificationRepository
import com.forgecircle.core.domain.repository.PlacementRepository
import com.forgecircle.core.domain.repository.ProfileRepository
import com.forgecircle.core.domain.repository.SupportRepository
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
    abstract fun bindLanguageRepository(impl: LanguageRepositoryImpl): LanguageRepository

    @Binds
    @Singleton
    abstract fun bindEventRepository(impl: EventRepositoryImpl): EventRepository

    @Binds
    @Singleton
    abstract fun bindFeatureFlagRepository(impl: FeatureFlagRepositoryImpl): FeatureFlagRepository

    @Binds
    @Singleton
    abstract fun bindGroupRepository(impl: GroupRepositoryImpl): GroupRepository

    @Binds
    @Singleton
    abstract fun bindMessageRepository(impl: MessageRepositoryImpl): MessageRepository

    @Binds
    @Singleton
    abstract fun bindNewsRepository(impl: NewsRepositoryImpl): NewsRepository

    @Binds
    @Singleton
    abstract fun bindNotificationRepository(impl: NotificationRepositoryImpl): NotificationRepository

    @Binds
    @Singleton
    abstract fun bindMentorshipRepository(impl: MentorshipRepositoryImpl): MentorshipRepository

    @Binds
    @Singleton
    abstract fun bindPlacementRepository(impl: PlacementRepositoryImpl): PlacementRepository

    @Binds
    @Singleton
    abstract fun bindAlumniGivingRepository(impl: AlumniGivingRepositoryImpl): AlumniGivingRepository

    @Binds
    @Singleton
    abstract fun bindCompanyRepository(impl: CompanyRepositoryImpl): CompanyRepository

    @Binds
    @Singleton
    abstract fun bindAdminRepository(impl: AdminRepositoryImpl): AdminRepository

    @Binds
    @Singleton
    abstract fun bindSupportRepository(impl: SupportRepositoryImpl): SupportRepository
}
