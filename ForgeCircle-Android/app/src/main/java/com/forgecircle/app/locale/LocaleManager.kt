package com.forgecircle.app.locale

import android.app.LocaleManager
import android.content.Context
import android.os.Build
import android.os.LocaleList
import com.forgecircle.core.datastore.SettingsDataStore
import dagger.hilt.android.qualifiers.ApplicationContext
import java.util.Locale
import javax.inject.Inject
import javax.inject.Singleton
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking

/**
 * LocaleManager — Manages app locale for the i18n language add-on system.
 *
 * Flow:
 *   1. User's preferred_locale is fetched from profiles table (via Supabase)
 *   2. This manager applies the locale to the app
 *   3. Android automatically loads the correct strings.xml variant
 *   4. For RTL languages (ar, ur, fa), Android automatically mirrors the layout
 *
 * Implementation:
 *   - Android 13+ (API 33): Uses LocaleManager service (per-app language API)
 *   - Pre-Android 13: Updates Configuration directly and recreates resources
 *
 * This does NOT require AppCompatActivity — works with ComponentActivity (Compose apps).
 */
@Singleton
class LocaleManager @Inject constructor(
    @ApplicationContext private val context: Context,
    private val settingsDataStore: SettingsDataStore,
) {
    companion object {
        const val DEFAULT_LOCALE = "en"
        val RTL_LOCALES = setOf("ar", "ur", "fa")
        val SUPPORTED_LOCALES = listOf("en", "hi", "ar", "ta", "bn")

        // Map our locale codes to Android language tags
        private val LOCALE_MAP = mapOf(
            "en" to "en",
            "hi" to "hi",
            "ar" to "ar",
            "ta" to "ta",
            "bn" to "bn",
        )
    }

    /**
     * Apply a locale to the app. This triggers a configuration change
     * and Android will reload strings from the appropriate values-* directory.
     *
     * For RTL languages, Android automatically sets layout direction to RTL.
     */
    fun applyLocale(localeCode: String) {
        val androidLocale = LOCALE_MAP[localeCode] ?: DEFAULT_LOCALE

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            // Android 13+ — use LocaleManager service (per-app language preference)
            val localeManager = context.getSystemService(LocaleManager::class.java)
            val locales = LocaleList.forLanguageTags(androidLocale)
            localeManager.applicationLocales = locales
        } else {
            // Pre-Android 13 — update Configuration directly
            @Suppress("DEPRECATION")
            val locale = Locale.forLanguageTag(androidLocale)
            Locale.setDefault(locale)
            val config = context.resources.configuration
            @Suppress("DEPRECATION")
            config.setLocale(locale)
            @Suppress("DEPRECATION")
            config.setLayoutDirection(locale)
            context.resources.updateConfiguration(config, context.resources.displayMetrics)
        }
    }

    /**
     * Apply the locale stored in [SettingsDataStore].
     *
     * On Android 13+ the system [LocaleManager] persists per-app locales, so this
     * mainly matters for pre-Android 13 and for applying a cached choice early in
     * the app lifecycle.
     */
    fun applyStoredLocale() {
        val stored = runBlocking {
            settingsDataStore.language.first()
        }
        if (getCurrentLocale() != stored) {
            applyLocale(stored)
        }
    }

    /**
     * Get the currently applied locale code.
     */
    fun getCurrentLocale(): String {
        val tag = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val localeManager = context.getSystemService(LocaleManager::class.java)
            val locales = localeManager.applicationLocales
            if (locales.isEmpty) DEFAULT_LOCALE else locales.toLanguageTags()
        } else {
            @Suppress("DEPRECATION")
            Locale.getDefault().toLanguageTag()
        }
        // Reverse map from Android tag to our code
        return LOCALE_MAP.entries.find { it.value == tag }?.key ?: DEFAULT_LOCALE
    }

    /**
     * Check if the current locale is RTL.
     */
    fun isRTL(): Boolean {
        return RTL_LOCALES.contains(getCurrentLocale())
    }

    /**
     * Reset to the default locale (English).
     */
    fun resetToDefault() {
        applyLocale(DEFAULT_LOCALE)
    }

    /**
     * Check if a locale is supported by the app.
     */
    fun isSupported(localeCode: String): Boolean {
        return SUPPORTED_LOCALES.contains(localeCode)
    }
}
