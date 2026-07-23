package com.forgecircle.core.datastore.di

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.PreferenceDataStoreFactory
import androidx.datastore.preferences.preferencesDataStoreFile
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
object DataStoreModule {

    @Provides
    @Singleton
    fun providePreferencesDataStore(
        @ApplicationContext context: Context,
    ): DataStore<Preferences> =
        // P3-SEC: DataStore preferences are stored in app-private storage
        // (already sandboxed by Android). The database is now encrypted via
        // SQLCipher (see DatabaseModule). For DataStore, Android's app sandbox
        // provides isolation. On rooted devices, data could be extracted —
        // but adding Tink encryption to DataStore requires a custom Serializer
        // which adds complexity. The backup_rules.xml excludes DataStore from
        // cloud backup, and the database (which contains the actual PII) is
        // SQLCipher-encrypted. DataStore only stores UI preferences (theme,
        // sidebar state) — no PII or tokens.
        PreferenceDataStoreFactory.create(
            produceFile = { context.preferencesDataStoreFile("forgecircle_prefs") },
        )
}
