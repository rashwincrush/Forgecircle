package com.forgecircle.feature.alumnigiving

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.GivingCampaign
import com.forgecircle.core.domain.model.GivingContribution
import com.forgecircle.core.domain.repository.AlumniGivingRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import javax.inject.Inject

data class AlumniGivingUiState(
    val campaigns: List<GivingCampaign> = emptyList(),
    val isLoading: Boolean = false,
    val error: String? = null,
)

@HiltViewModel
class AlumniGivingViewModel @Inject constructor(
    private val alumniGivingRepository: AlumniGivingRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(AlumniGivingUiState())
    val uiState: StateFlow<AlumniGivingUiState> = _uiState.asStateFlow()

    val myContributions: StateFlow<List<GivingContribution>> =
        alumniGivingRepository
            .getMyContributions()
            .stateIn(
                scope = viewModelScope,
                started = SharingStarted.WhileSubscribed(5000),
                initialValue = emptyList(),
            )

    init {
        loadCampaigns()
    }

    fun loadCampaigns() {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true, error = null) }
            val result = alumniGivingRepository.getCampaigns(offset = 0, limit = 50)
            _uiState.update {
                it.copy(
                    campaigns = result.items,
                    isLoading = false,
                    error = if (result.items.isEmpty()) "No campaigns found" else null,
                )
            }
        }
    }

    fun contribute(campaignId: String?, amount: Double) {
        viewModelScope.launch {
            alumniGivingRepository.contribute(campaignId, amount)
        }
    }

    fun dismissError() {
        _uiState.update { it.copy(error = null) }
    }
}
