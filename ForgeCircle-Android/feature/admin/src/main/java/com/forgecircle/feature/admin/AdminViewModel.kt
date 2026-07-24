package com.forgecircle.feature.admin

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AdminRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import javax.inject.Inject

data class AdminUiState(
    val isLoading: Boolean = false,
    val error: String? = null,
)

@HiltViewModel
class AdminViewModel @Inject constructor(
    private val adminRepository: AdminRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(AdminUiState())
    val uiState: StateFlow<AdminUiState> = _uiState.asStateFlow()

    val worklist: StateFlow<List<Profile>> =
        adminRepository
            .getWorklist()
            .stateIn(
                scope = viewModelScope,
                started = SharingStarted.WhileSubscribed(5000),
                initialValue = emptyList(),
            )

    fun approveUser(userId: String) {
        viewModelScope.launch {
            adminRepository.approveUser(userId)
        }
    }

    fun rejectUser(userId: String) {
        viewModelScope.launch {
            adminRepository.rejectUser(userId)
        }
    }

    fun blockUser(userId: String) {
        viewModelScope.launch {
            adminRepository.blockUser(userId)
        }
    }

    fun dismissError() {
        _uiState.update { it.copy(error = null) }
    }
}
