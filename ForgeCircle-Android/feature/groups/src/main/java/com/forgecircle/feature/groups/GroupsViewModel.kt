package com.forgecircle.feature.groups

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.Group
import com.forgecircle.core.domain.repository.GroupRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import javax.inject.Inject

/**
 * UI state for the groups screen.
 */
data class GroupsUiState(
    val groups: List<Group> = emptyList(),
    val isLoading: Boolean = false,
    val error: String? = null,
)

/**
 * ViewModel for the groups feature.
 *
 * Exposes public group listings and join actions from [GroupRepository].
 */
@HiltViewModel
class GroupsViewModel @Inject constructor(
    private val groupRepository: GroupRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(GroupsUiState())
    val uiState: StateFlow<GroupsUiState> = _uiState.asStateFlow()

    init {
        loadGroups()
    }

    fun loadGroups() {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true, error = null) }
            val result = groupRepository.getGroups(query = null, offset = 0, limit = 50)
            _uiState.update {
                it.copy(
                    groups = result.items,
                    isLoading = false,
                    error = if (result.items.isEmpty()) "No groups found" else null,
                )
            }
        }
    }

    fun joinGroup(groupId: String) {
        viewModelScope.launch {
            groupRepository.joinGroup(groupId)
        }
    }

    fun dismissError() {
        _uiState.update { it.copy(error = null) }
    }
}
