package com.forgecircle.feature.directory

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.Connection
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.DirectoryRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import io.github.jan.supabase.auth.Auth
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import javax.inject.Inject

/**
 * UI state for the directory screen.
 */
data class DirectoryUiState(
    val query: String = "",
    val profiles: List<Profile> = emptyList(),
    val isLoading: Boolean = false,
    val error: String? = null,
    val activeFilters: Map<String, String> = emptyMap(),
)

/**
 * ViewModel for the alumni directory feature.
 *
 * Exposes search results, reactive connections, and bookmarks from
 * [DirectoryRepository].
 */
@HiltViewModel
class DirectoryViewModel @Inject constructor(
    private val directoryRepository: DirectoryRepository,
    private val auth: Auth,
) : ViewModel() {

    private val _uiState = MutableStateFlow(DirectoryUiState())
    val uiState: StateFlow<DirectoryUiState> = _uiState.asStateFlow()

    val currentUserId: String? = auth.currentUserOrNull()?.id

    val connections: StateFlow<List<Connection>> =
        directoryRepository
            .getConnections()
            .stateIn(
                scope = viewModelScope,
                started = SharingStarted.WhileSubscribed(5000),
                initialValue = emptyList(),
            )

    val bookmarks: StateFlow<List<Profile>> =
        directoryRepository
            .getBookmarks()
            .stateIn(
                scope = viewModelScope,
                started = SharingStarted.WhileSubscribed(5000),
                initialValue = emptyList(),
            )

    init {
        loadDirectory()
    }

    fun onQueryChange(query: String) {
        _uiState.update { it.copy(query = query) }
        loadDirectory()
    }

    fun setFilter(key: String, value: String) {
        _uiState.update {
            it.copy(activeFilters = it.activeFilters + (key to value))
        }
        loadDirectory()
    }

    fun clearFilter(key: String) {
        _uiState.update {
            it.copy(activeFilters = it.activeFilters - key)
        }
        loadDirectory()
    }

    fun sendConnection(userId: String) {
        viewModelScope.launch {
            directoryRepository.sendConnection(userId)
        }
    }

    fun acceptConnection(connectionId: String) {
        viewModelScope.launch {
            directoryRepository.acceptConnection(connectionId)
        }
    }

    fun requestMentorship(mentorId: String, message: String, goals: String) {
        viewModelScope.launch {
            directoryRepository.requestMentorship(mentorId, message, goals)
                .onSuccess { _uiState.update { state -> state.copy(error = "Mentorship request sent") } }
                .onFailure { t -> _uiState.update { state -> state.copy(error = t.message ?: "Mentorship request failed") } }
        }
    }

    fun dismissError() {
        _uiState.update { it.copy(error = null) }
    }

    private fun loadDirectory() {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true, error = null) }
            val state = _uiState.value
            val result = directoryRepository.searchDirectory(
                query = state.query,
                filters = state.activeFilters,
                offset = 0,
                limit = 50,
            )
            _uiState.update {
                it.copy(
                    profiles = result.items,
                    isLoading = false,
                    error = if (result.items.isEmpty() && state.query.isNotBlank()) {
                        "No profiles found"
                    } else {
                        null
                    },
                )
            }
        }
    }
}
