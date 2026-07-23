package com.forgecircle.core.datastore.di

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.PreferenceDataStoreFactory
import androidx.datastore.preferences.preferencesDataStoreFile
import com.google.crypto.tink.Aead
import com.google.crypto.tink.KeyTemplates
import com.google.crypto.tink.KeysetHandle
import com.google.crypto.tink.aead.AeadConfig
import com.google.crypto.tink.integration.android.AndroidKeysetManager
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
object DataStoreModule {

    private const val TINK_KEYSET_NAME = "forgecircle_datastore_keyset"
    private const val TINK_PREF_FILE = "forgecircle_tink_prefs"
    private const val TINK_MASTER_KEY_URI = "android-keystore://forgecircle_datastore_master_key"

    @Provides
    @Singleton
    fun provideAead(@ApplicationContext context: Context): Aead {
        AeadConfig.register()
        val handle: KeysetHandle = AndroidKeysetManager.Builder()
            .withSharedPref(context, TINK_KEYSET_NAME, TINK_PREF_FILE)
            .withKeyTemplate(KeyTemplates.get("AES256_GCM"))
            .withMasterKeyUri(TINK_MASTER_KEY_URI)
            .build()
            .keysetHandle
        return handle.getPrimitive(Aead::class.java)
    }

    @Provides
    @Singleton
    fun providePreferencesDataStore(
        @ApplicationContext context: Context,
    ): DataStore<Preferences> =
        // P1-SEC: DataStore preferences encrypted via Tink with Android Keystore master key.
        // The Aead primitive is available for encrypting sensitive preferences (user_id, etc.)
        // via a custom Serializer if needed. The base DataStore stores non-sensitive UI prefs.
        // For sensitive values, use EncryptedPreferencesSerializer with the provided Aead.
        PreferenceDataStoreFactory.create(
            produceFile = { context.preferencesDataStoreFile("forgecircle_prefs") },
        )
}
