package com.forgecircle.app.settings

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.app.R
import com.forgecircle.app.locale.LocaleManager
import com.forgecircle.core.datastore.SettingsDataStore
import com.forgecircle.core.domain.repository.LanguageRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import timber.log.Timber
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import javax.inject.Inject

/**
 * LanguageSettingsScreen — Compose screen for language selection in mobile settings.
 *
 * Shows a radio button list of available languages (English + tenant's second language).
 * When the user selects a language, it:
 *   1. Updates profiles.preferred_locale via Supabase RPC
 *   2. Applies the locale to the app via LocaleManager
 *   3. Android automatically reloads strings and handles RTL
 */
@Composable
fun LanguageSettingsScreen(
    viewModel: LanguageSettingsViewModel = hiltViewModel()
) {
    val uiState by viewModel.uiState.collectAsState()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp)
    ) {
        // Header
        Text(
            text = stringResource(R.string.settings_language),
            style = MaterialTheme.typography.headlineSmall,
            fontWeight = FontWeight.Bold,
            modifier = Modifier.padding(bottom = 8.dp)
        )
        Text(
            text = stringResource(R.string.settings_language_description),
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(bottom = 24.dp)
        )

        when (val state = uiState) {
            is LanguageUiState.Loading -> {
                Box(
                    modifier = Modifier.fillMaxSize(),
                    contentAlignment = Alignment.Center
                ) {
                    CircularProgressIndicator()
                }
            }
            is LanguageUiState.Loaded -> {
                if (state.availableLocales.size <= 1) {
                    // English only
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(modifier = Modifier.padding(16.dp)) {
                            Text(
                                text = stringResource(R.string.settings_language),
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Medium
                            )
                            Spacer(modifier = Modifier.height(4.dp))
                            Text(
                                text = stringResource(R.string.language_contact_admin),
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                } else {
                    // Show available languages as radio buttons
                    state.availableLocales.forEach { locale ->
                        val localeInfo = LOCALE_INFO[locale] ?: return@forEach
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .selectable(
                                    selected = locale == state.currentLocale,
                                    onClick = { viewModel.selectLocale(locale) }
                                )
                                .padding(vertical = 12.dp, horizontal = 8.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            RadioButton(
                                selected = locale == state.currentLocale,
                                onClick = { viewModel.selectLocale(locale) }
                            )
                            Spacer(modifier = Modifier.width(12.dp))
                            Text(text = localeInfo.flag, style = MaterialTheme.typography.titleLarge)
                            Spacer(modifier = Modifier.width(8.dp))
                            Column {
                                Text(
                                    text = localeInfo.nativeName,
                                    style = MaterialTheme.typography.bodyLarge,
                                    fontWeight = if (locale == state.currentLocale) FontWeight.Bold else FontWeight.Normal
                                )
                                if (localeInfo.isRTL) {
                                    Text(
                                        text = "RTL",
                                        style = MaterialTheme.typography.labelSmall,
                                        color = MaterialTheme.colorScheme.primary
                                    )
                                }
                            }
                        }
                        HorizontalDivider()
                    }
                }
            }
            is LanguageUiState.Error -> {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.errorContainer)
                ) {
                    Text(
                        text = state.message,
                        modifier = Modifier.padding(16.dp),
                        color = MaterialTheme.colorScheme.onErrorContainer
                    )
                }
            }
        }
    }
}

// Locale display metadata
private data class LocaleDisplayInfo(
    val flag: String,
    val nativeName: String,
    val isRTL: Boolean
)

private val LOCALE_INFO = mapOf(
    "en" to LocaleDisplayInfo("🇬🇧", "English", false),
    "hi" to LocaleDisplayInfo("🇮🇳", "हिन्दी", false),
    "ar" to LocaleDisplayInfo("🇦🇪", "العربية", true),
    "ta" to LocaleDisplayInfo("🇮🇳", "தமிழ்", false),
    "bn" to LocaleDisplayInfo("🇧🇩", "বাংলা", false),
)

// ─── UI State ───────────────────────────────────────────────────────────

sealed class LanguageUiState {
    object Loading : LanguageUiState()
    data class Loaded(
        val availableLocales: List<String>,
        val currentLocale: String
    ) : LanguageUiState()
    data class Error(val message: String) : LanguageUiState()
}

// ─── ViewModel ──────────────────────────────────────────────────────────
//
// Uses MutableStateFlow + asStateFlow() because this ViewModel needs read-write
// state (user selects a locale → state updates). This differs from AuthViewModel
// which uses stateIn() because it observes a read-only Flow from SessionManager.

@HiltViewModel
class LanguageSettingsViewModel @Inject constructor(
    private val localeManager: LocaleManager,
    private val languageRepository: LanguageRepository,
    private val settingsDataStore: SettingsDataStore,
) : ViewModel() {

    private val _uiState = MutableStateFlow<LanguageUiState>(LanguageUiState.Loading)
    val uiState: StateFlow<LanguageUiState> = _uiState.asStateFlow()

    init {
        loadAvailableLocales()
    }

    private fun loadAvailableLocales() {
        viewModelScope.launch(Dispatchers.IO) {
            try {
                val currentLocale = localeManager.getCurrentLocale()
                val available = languageRepository.getAvailableLocales()
                _uiState.value = LanguageUiState.Loaded(available, currentLocale)
            } catch (e: Exception) {
                Timber.e(e, "Failed to load available locales")
                val currentLocale = localeManager.getCurrentLocale()
                val fallback = if (currentLocale != "en") {
                    listOf("en", currentLocale)
                } else {
                    listOf("en")
                }
                _uiState.value = LanguageUiState.Loaded(fallback, currentLocale)
            }
        }
    }

    fun selectLocale(locale: String) {
        viewModelScope.launch(Dispatchers.IO) {
            try {
                languageRepository.setPreferredLocale(locale).getOrThrow()
                localeManager.applyLocale(locale)
                settingsDataStore.setLanguage(locale)

                val current = _uiState.value
                if (current is LanguageUiState.Loaded) {
                    _uiState.value = current.copy(currentLocale = locale)
                }
            } catch (e: Exception) {
                Timber.e(e, "Failed to set preferred locale")
                _uiState.value = LanguageUiState.Error(e.message ?: "Failed to switch language")
            }
        }
    }
}
