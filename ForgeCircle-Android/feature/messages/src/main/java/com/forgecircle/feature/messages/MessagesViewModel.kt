package com.forgecircle.feature.messages

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.domain.model.Conversation
import com.forgecircle.core.domain.model.Message
import com.forgecircle.core.domain.repository.MessageRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import javax.inject.Inject

data class MessagesUiState(
    val conversations: List<Conversation> = emptyList(),
    val messages: List<Message> = emptyList(),
    val selectedConversationId: String? = null,
    val isLoading: Boolean = false,
    val error: String? = null,
    val draftMessage: String = "",
)

@HiltViewModel
class MessagesViewModel @Inject constructor(
    private val messageRepository: MessageRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(MessagesUiState())
    val uiState: StateFlow<MessagesUiState> = _uiState.asStateFlow()

    val conversations: StateFlow<List<Conversation>> =
        messageRepository
            .getConversations()
            .stateIn(
                scope = viewModelScope,
                started = SharingStarted.WhileSubscribed(5000),
                initialValue = emptyList(),
            )

    fun selectConversation(conversationId: String) {
        _uiState.update { it.copy(selectedConversationId = conversationId) }
        viewModelScope.launch {
            messageRepository.getMessages(conversationId).collect { msgs ->
                _uiState.update { it.copy(messages = msgs) }
            }
        }
    }

    fun updateDraft(text: String) {
        _uiState.update { it.copy(draftMessage = text) }
    }

    fun sendMessage() {
        val conversationId = _uiState.value.selectedConversationId ?: return
        val content = _uiState.value.draftMessage.trim()
        if (content.isBlank()) return
        viewModelScope.launch {
            messageRepository.sendMessage(conversationId, content)
            _uiState.update { it.copy(draftMessage = "") }
        }
    }

    fun dismissError() {
        _uiState.update { it.copy(error = null) }
    }
}
