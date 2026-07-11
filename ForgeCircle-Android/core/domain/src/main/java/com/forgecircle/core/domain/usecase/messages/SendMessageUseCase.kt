package com.forgecircle.core.domain.usecase.messages

import com.forgecircle.core.domain.model.Message
import com.forgecircle.core.domain.repository.MessageRepository

/**
 * Use case for sending a message in a conversation.
 */
class SendMessageUseCase(
    private val messageRepository: MessageRepository,
) {
    suspend operator fun invoke(conversationId: String, content: String): Message? =
        messageRepository.sendMessage(conversationId, content)
}
