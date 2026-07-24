package com.forgecircle.feature.events

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.Event
import com.forgecircle.core.domain.repository.EventRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import javax.inject.Inject

/**
 * UI state for the events screen.
 */
data class EventsUiState(
    val events: List<Event> = emptyList(),
    val isLoading: Boolean = false,
    val error: String? = null,
)

/**
 * ViewModel for the events feature.
 *
 * Exposes event listings and RSVP actions from [EventRepository].
 */
@HiltViewModel
class EventsViewModel @Inject constructor(
    private val eventRepository: EventRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(EventsUiState())
    val uiState: StateFlow<EventsUiState> = _uiState.asStateFlow()

    val myRegistrations: StateFlow<List<Event>> =
        eventRepository
            .getMyRegistrations()
            .stateIn(
                scope = viewModelScope,
                started = SharingStarted.WhileSubscribed(5000),
                initialValue = emptyList(),
            )

    init {
        loadEvents()
    }

    fun loadEvents() {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true, error = null) }
            val result = eventRepository.getEvents(offset = 0, limit = 50)
            _uiState.update {
                it.copy(
                    events = result.items,
                    isLoading = false,
                    error = if (result.items.isEmpty()) "No events found" else null,
                )
            }
        }
    }

    fun rsvp(eventId: String, status: String) {
        viewModelScope.launch {
            eventRepository.rsvpEvent(eventId, status)
        }
    }

    fun dismissError() {
        _uiState.update { it.copy(error = null) }
    }
}
