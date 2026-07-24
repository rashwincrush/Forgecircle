package com.forgecircle.feature.placement

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.PlacementDrive
import com.forgecircle.core.domain.repository.PlacementRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import javax.inject.Inject

data class PlacementUiState(
    val drives: List<PlacementDrive> = emptyList(),
    val isLoading: Boolean = false,
    val error: String? = null,
)

@HiltViewModel
class PlacementViewModel @Inject constructor(
    private val placementRepository: PlacementRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(PlacementUiState())
    val uiState: StateFlow<PlacementUiState> = _uiState.asStateFlow()

    init {
        loadDrives()
    }

    fun loadDrives() {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true, error = null) }
            val result = placementRepository.getDrives(offset = 0, limit = 50)
            _uiState.update {
                it.copy(
                    drives = result.items,
                    isLoading = false,
                    error = if (result.items.isEmpty()) "No placement drives found" else null,
                )
            }
        }
    }

    fun applyToDrive(driveId: String) {
        viewModelScope.launch {
            placementRepository.applyToDrive(driveId)
        }
    }

    fun dismissError() {
        _uiState.update { it.copy(error = null) }
    }
}
