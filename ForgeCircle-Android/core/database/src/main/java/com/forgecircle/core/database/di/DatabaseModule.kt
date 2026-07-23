package com.forgecircle.core.database.di

import android.content.Context
import androidx.room.Room
import com.forgecircle.core.database.ForgeCircleDatabase
import com.forgecircle.core.database.dao.EventDao
import com.forgecircle.core.database.dao.FeatureFlagDao
import com.forgecircle.core.database.dao.GroupDao
import com.forgecircle.core.database.dao.JobDao
import com.forgecircle.core.database.dao.MessageDao
import com.forgecircle.core.database.dao.NotificationDao
import com.forgecircle.core.database.dao.ProfileDao
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
object DatabaseModule {

    @Provides
    @Singleton
    fun provideDatabase(
        @ApplicationContext context: Context,
    ): ForgeCircleDatabase =
        Room.databaseBuilder(
            context,
            ForgeCircleDatabase::class.java,
            ForgeCircleDatabase.DATABASE_NAME,
        )
            // P1-SEC: Only allow destructive migration on downgrade (rollbacks).
            // Upgrades must use explicit migrations via addMigrations() to preserve user data.
            .fallbackToDestructiveMigrationOnDowngrade()
            .build()

    @Provides
    fun provideProfileDao(db: ForgeCircleDatabase): ProfileDao = db.profileDao()

    @Provides
    fun provideJobDao(db: ForgeCircleDatabase): JobDao = db.jobDao()

    @Provides
    fun provideEventDao(db: ForgeCircleDatabase): EventDao = db.eventDao()

    @Provides
    fun provideGroupDao(db: ForgeCircleDatabase): GroupDao = db.groupDao()

    @Provides
    fun provideMessageDao(db: ForgeCircleDatabase): MessageDao = db.messageDao()

    @Provides
    fun provideNotificationDao(db: ForgeCircleDatabase): NotificationDao = db.notificationDao()

    @Provides
    fun provideFeatureFlagDao(db: ForgeCircleDatabase): FeatureFlagDao = db.featureFlagDao()
}
