package com.forgecircle.feature.profile

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.ProfileRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.launchIn
import kotlinx.coroutines.flow.onEach
import kotlinx.coroutines.launch
import timber.log.Timber
import javax.inject.Inject

/**
 * UI state for the profile screen.
 */
data class ProfileUiState(
    val profile: Profile? = null,
    val isLoading: Boolean = true,
    val error: String? = null,
)

/**
 * ViewModel for the profile feature.
 *
 * Observes the current user's profile reactively via [ProfileRepository] and
 * exposes read/update/avatar actions.
 */
@HiltViewModel
class ProfileViewModel @Inject constructor(
    private val profileRepository: ProfileRepository,
) : ViewModel() {

    var uiState by mutableStateOf(ProfileUiState())
        private set

    init {
        profileRepository.getProfile()
            .onEach { profile ->
                uiState = uiState.copy(
                    profile = profile,
                    isLoading = false,
                    error = if (profile == null) uiState.error else null,
                )
            }
            .launchIn(viewModelScope)
    }

    fun updateProfile(updates: Map<String, Any?>) {
        viewModelScope.launch {
            uiState = uiState.copy(isLoading = true)
            val updated = profileRepository.updateProfile(updates)
            uiState = if (updated != null) {
                uiState.copy(profile = updated, isLoading = false, error = null)
            } else {
                uiState.copy(isLoading = false, error = "Failed to update profile")
            }
        }
    }

    fun uploadAvatar(bytes: ByteArray, mimeType: String) {
        viewModelScope.launch {
            uiState = uiState.copy(isLoading = true)
            val updated = profileRepository.uploadAvatar(bytes, mimeType)
            uiState = if (updated != null) {
                uiState.copy(profile = updated, isLoading = false, error = null)
            } else {
                uiState.copy(isLoading = false, error = "Failed to upload avatar")
            }
        }
    }

    fun dismissError() {
        uiState = uiState.copy(error = null)
    }
}
