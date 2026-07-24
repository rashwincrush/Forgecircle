package com.forgecircle.feature.mentorship

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.MentorshipRelationship
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.MentorshipRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import javax.inject.Inject

data class MentorshipUiState(
    val mentors: List<Profile> = emptyList(),
    val isLoading: Boolean = false,
    val error: String? = null,
    val requestMessage: String = "",
)

@HiltViewModel
class MentorshipViewModel @Inject constructor(
    private val mentorshipRepository: MentorshipRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(MentorshipUiState())
    val uiState: StateFlow<MentorshipUiState> = _uiState.asStateFlow()

    val myRequests: StateFlow<List<MentorshipRelationship>> =
        mentorshipRepository
            .getMyRequests()
            .stateIn(
                scope = viewModelScope,
                started = SharingStarted.WhileSubscribed(5000),
                initialValue = emptyList(),
            )

    val requestsToMe: StateFlow<List<MentorshipRelationship>> =
        mentorshipRepository
            .getRequestsToMe()
            .stateIn(
                scope = viewModelScope,
                started = SharingStarted.WhileSubscribed(5000),
                initialValue = emptyList(),
            )

    init {
        loadMentors()
    }

    fun loadMentors() {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true, error = null) }
            val result = mentorshipRepository.findMentors(offset = 0, limit = 50)
            _uiState.update {
                it.copy(
                    mentors = result.items,
                    isLoading = false,
                    error = if (result.items.isEmpty()) "No mentors found" else null,
                )
            }
        }
    }

    fun updateRequestMessage(text: String) {
        _uiState.update { it.copy(requestMessage = text) }
    }

    fun sendRequest(mentorId: String) {
        val message = _uiState.value.requestMessage.trim()
        if (message.isBlank()) return
        viewModelScope.launch {
            mentorshipRepository.sendRequest(mentorId, message)
            _uiState.update { it.copy(requestMessage = "") }
        }
    }

    fun acceptRequest(requestId: String) {
        viewModelScope.launch {
            mentorshipRepository.acceptRequest(requestId)
        }
    }

    fun rejectRequest(requestId: String) {
        viewModelScope.launch {
            mentorshipRepository.rejectRequest(requestId)
        }
    }

    fun dismissError() {
        _uiState.update { it.copy(error = null) }
    }
}
