package com.forgecircle.feature.events

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.Event
import com.forgecircle.core.domain.repository.EventRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import timber.log.Timber
import javax.inject.Inject

data class EventDetailUiState(
    val event: Event? = null,
    val isLoading: Boolean = false,
    val error: String? = null,
    val hasRsvped: Boolean = false,
    val isRsvping: Boolean = false,
    val rsvpError: String? = null,
)

@HiltViewModel
class EventDetailViewModel @Inject constructor(
    private val eventRepository: EventRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(EventDetailUiState())
    val uiState: StateFlow<EventDetailUiState> = _uiState.asStateFlow()

    fun loadEvent(eventId: String) {
        _uiState.update { it.copy(isLoading = true, error = null) }
        viewModelScope.launch {
            try {
                val event = eventRepository.getEvent(eventId)
                _uiState.update {
                    it.copy(
                        event = event,
                        isLoading = false,
                        error = if (event == null) "Event not found" else null,
                    )
                }
            } catch (e: Exception) {
                Timber.w(e, "Failed to load event %s", eventId)
                _uiState.update { it.copy(isLoading = false, error = e.message ?: "Failed to load event") }
            }
        }
    }

    fun toggleRsvp() {
        val eventId = _uiState.value.event?.id ?: return
        val currentlyRsvped = _uiState.value.hasRsvped
        _uiState.update { it.copy(isRsvping = true, rsvpError = null) }
        viewModelScope.launch {
            try {
                val status = if (currentlyRsvped) "not_going" else "going"
                val success = eventRepository.rsvpEvent(eventId, status)
                _uiState.update {
                    it.copy(
                        isRsvping = false,
                        hasRsvped = success && !currentlyRsvped,
                        rsvpError = if (!success) "Failed to update RSVP" else null,
                    )
                }
            } catch (e: Exception) {
                Timber.w(e, "Failed to RSVP for event %s", eventId)
                _uiState.update { it.copy(isRsvping = false, rsvpError = e.message ?: "Failed to update RSVP") }
            }
        }
    }
}
