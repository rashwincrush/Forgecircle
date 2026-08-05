package com.forgecircle.feature.groups

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.Group
import com.forgecircle.core.domain.model.GroupPost
import com.forgecircle.core.domain.repository.GroupRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import timber.log.Timber
import javax.inject.Inject

data class GroupDetailUiState(
    val group: Group? = null,
    val posts: List<GroupPost> = emptyList(),
    val isLoading: Boolean = false,
    val error: String? = null,
    val hasJoined: Boolean = false,
    val isJoining: Boolean = false,
    val joinError: String? = null,
)

@HiltViewModel
class GroupDetailViewModel @Inject constructor(
    private val groupRepository: GroupRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(GroupDetailUiState())
    val uiState: StateFlow<GroupDetailUiState> = _uiState.asStateFlow()

    fun loadGroup(groupId: String) {
        _uiState.update { it.copy(isLoading = true, error = null) }
        viewModelScope.launch {
            try {
                val group = groupRepository.getGroup(groupId)
                _uiState.update {
                    it.copy(
                        group = group,
                        isLoading = false,
                        error = if (group == null) "Group not found" else null,
                        hasJoined = group?.memberRole != null && group.memberRole != "pending",
                    )
                }
            } catch (e: Exception) {
                Timber.w(e, "Failed to load group %s", groupId)
                _uiState.update { it.copy(isLoading = false, error = e.message ?: "Failed to load group") }
            }
        }
    }

    fun joinGroup() {
        val groupId = _uiState.value.group?.id ?: return
        _uiState.update { it.copy(isJoining = true, joinError = null) }
        viewModelScope.launch {
            try {
                val success = groupRepository.joinGroup(groupId)
                _uiState.update {
                    it.copy(
                        isJoining = false,
                        hasJoined = success,
                        joinError = if (!success) "Failed to join group" else null,
                    )
                }
            } catch (e: Exception) {
                Timber.w(e, "Failed to join group %s", groupId)
                _uiState.update { it.copy(isJoining = false, joinError = e.message ?: "Failed to join group") }
            }
        }
    }
}
