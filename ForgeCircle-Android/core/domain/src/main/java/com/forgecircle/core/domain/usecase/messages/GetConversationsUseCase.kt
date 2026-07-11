package com.forgecircle.core.domain.usecase.messages

import com.forgecircle.core.domain.model.Conversation
import com.forgecircle.core.domain.repository.MessageRepository
import kotlinx.coroutines.flow.Flow

/**
 * Use case for observing the current user's conversations.
 */
class GetConversationsUseCase(
    private val messageRepository: MessageRepository,
) {
    operator fun invoke(): Flow<List<Conversation>> = messageRepository.getConversations()
}
