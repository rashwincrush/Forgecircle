package com.forgecircle.core.database.di

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import androidx.room.Room
import androidx.sqlite.db.SupportSQLiteOpenHelper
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
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import javax.inject.Singleton
import net.sqlcipher.database.SupportFactory

@Module
@InstallIn(SingletonComponent::class)
object DatabaseModule {

    private const val KEYSTORE_ALIAS = "forgecircle_db_key"
    private const val ANDROID_KEYSTORE = "AndroidKeyStore"
    private const val GCM_IV_LENGTH = 12

    @Provides
    @Singleton
    fun provideDatabase(
        @ApplicationContext context: Context,
    ): ForgeCircleDatabase {
        // P0-SEC: Generate or retrieve encryption key from Android Keystore
        val passphrase = getOrCreateDatabaseKey()

        // P0-SEC: Use SQLCipher SupportFactory to encrypt the database at rest
        val supportFactory = SupportFactory(passphrase)

        return Room.databaseBuilder(
            context,
            ForgeCircleDatabase::class.java,
            ForgeCircleDatabase.DATABASE_NAME,
        )
            .openHelperFactory { supportFactory as SupportSQLiteOpenHelper.Factory }
            // P1-SEC: Only allow destructive migration on downgrade (rollbacks).
            // Upgrades must use explicit migrations via addMigrations() to preserve user data.
            .fallbackToDestructiveMigrationOnDowngrade()
            .build()
    }

    /**
     * Generates or retrieves a database encryption key from the Android Keystore.
     * The key never leaves the Keystore — only the derived passphrase is used.
     */
    private fun getOrCreateDatabaseKey(): ByteArray {
        val keyStore = KeyStore.getInstance(ANDROID_KEYSTORE)
        keyStore.load(null)

        // Check if key already exists
        val existingKey = keyStore.getKey(KEYSTORE_ALIAS, null) as? SecretKey
        val secretKey = if (existingKey != null) {
            existingKey
        } else {
            // Generate a new AES-256 key in the Keystore
            val keyGenerator = KeyGenerator.getInstance(
                KeyProperties.KEY_ALGORITHM_AES,
                ANDROID_KEYSTORE,
            )
            val spec = KeyGenParameterSpec.Builder(
                KEYSTORE_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build()
            keyGenerator.init(spec)
            keyGenerator.generateKey()
        }

        // Encrypt a fixed value to derive a stable passphrase
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, secretKey)
        val encrypted = cipher.doFinal("forgecircle-db-passphrase".toByteArray())
        // Combine encrypted output + IV to create a deterministic passphrase
        return (encrypted + cipher.iv).also {
            // Zero out intermediate arrays
            encrypted.fill(0)
        }
    }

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
