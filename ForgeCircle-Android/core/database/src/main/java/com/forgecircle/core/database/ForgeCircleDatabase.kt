package com.forgecircle.core.database

import androidx.room.Database
import androidx.room.RoomDatabase
import androidx.room.TypeConverters
import com.forgecircle.core.database.converter.Converters
import com.forgecircle.core.database.dao.EventDao
import com.forgecircle.core.database.dao.FeatureFlagDao
import com.forgecircle.core.database.dao.GroupDao
import com.forgecircle.core.database.dao.JobDao
import com.forgecircle.core.database.dao.MessageDao
import com.forgecircle.core.database.dao.NotificationDao
import com.forgecircle.core.database.dao.ProfileDao
import com.forgecircle.core.database.entity.EventEntity
import com.forgecircle.core.database.entity.FeatureFlagEntity
import com.forgecircle.core.database.entity.GroupEntity
import com.forgecircle.core.database.entity.JobEntity
import com.forgecircle.core.database.entity.MessageEntity
import com.forgecircle.core.database.entity.NotificationEntity
import com.forgecircle.core.database.entity.ProfileEntity

@Database(
    entities = [
        ProfileEntity::class,
        JobEntity::class,
        EventEntity::class,
        GroupEntity::class,
        MessageEntity::class,
        NotificationEntity::class,
        FeatureFlagEntity::class,
    ],
    version = 1,
    exportSchema = false,
)
@TypeConverters(Converters::class)
abstract class ForgeCircleDatabase : RoomDatabase() {
    abstract fun profileDao(): ProfileDao
    abstract fun jobDao(): JobDao
    abstract fun eventDao(): EventDao
    abstract fun groupDao(): GroupDao
    abstract fun messageDao(): MessageDao
    abstract fun notificationDao(): NotificationDao
    abstract fun featureFlagDao(): FeatureFlagDao

    companion object {
        const val DATABASE_NAME = "forgecircle.db"
    }
}
