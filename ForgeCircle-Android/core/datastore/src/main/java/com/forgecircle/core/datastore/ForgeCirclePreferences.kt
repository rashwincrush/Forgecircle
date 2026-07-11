package com.forgecircle.core.datastore

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.preferencesDataStore

/**
 * Top-level DataStore holder for the ForgeCircle preferences file.
 *
 * Using the top-level [preferencesDataStore] delegate guarantees a single
 * process-wide [DataStore] instance per file name, which is the idiomatic
 * DataStore 1.1.x usage pattern.
 */
val Context.forgeCirclePreferencesDataStore: DataStore<Preferences> by preferencesDataStore(
    name = PREFERENCES_NAME,
)

internal const val PREFERENCES_NAME = "forgecircle_prefs"
