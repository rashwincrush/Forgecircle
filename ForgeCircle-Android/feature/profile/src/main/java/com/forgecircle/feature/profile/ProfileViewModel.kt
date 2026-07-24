package com.forgecircle.feature.profile

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.ProfileRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.launchIn
import kotlinx.coroutines.flow.onEach
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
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

    private val _uiState = MutableStateFlow(ProfileUiState())
    val uiState: StateFlow<ProfileUiState> = _uiState.asStateFlow()

    init {
        profileRepository.getProfile()
            .onEach { profile ->
                _uiState.update { current ->
                    current.copy(
                        profile = profile,
                        isLoading = false,
                        error = if (profile == null && current.error == null) "No profile found" else current.error,
                    )
                }
            }
            .launchIn(viewModelScope)
    }

    fun updateProfile(updates: Map<String, Any?>) {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true) }
            val updated = profileRepository.updateProfile(updates)
            _uiState.update {
                if (updated != null) {
                    it.copy(profile = updated, isLoading = false, error = null)
                } else {
                    it.copy(isLoading = false, error = "Failed to update profile")
                }
            }
        }
    }

    fun uploadAvatar(bytes: ByteArray, mimeType: String) {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true) }
            val updated = profileRepository.uploadAvatar(bytes, mimeType)
            _uiState.update {
                if (updated != null) {
                    it.copy(profile = updated, isLoading = false, error = null)
                } else {
                    it.copy(isLoading = false, error = "Failed to upload avatar")
                }
            }
        }
    }

    fun dismissError() {
        _uiState.update { it.copy(error = null) }
    }
}
