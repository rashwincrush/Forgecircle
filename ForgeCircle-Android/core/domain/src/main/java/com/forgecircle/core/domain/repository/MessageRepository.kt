package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.Conversation
import com.forgecircle.core.domain.model.Message
import kotlinx.coroutines.flow.Flow

/**
 * Repository for direct messaging (conversations and messages).
 */
interface MessageRepository {

    /**
     * Get the current user's conversations as a reactive stream.
     */
    fun getConversations(): Flow<List<Conversation>>

    /**
     * Get messages for a conversation as a reactive stream.
     */
    fun getMessages(conversationId: String): Flow<List<Message>>

    /**
     * Send a message in a conversation.
     * @return The sent [Message], or `null` on failure.
     */
    suspend fun sendMessage(conversationId: String, content: String): Message?

    /**
     * Create or retrieve a conversation with a set of participants.
     * @param participantIds User IDs to include in the conversation.
     * @return The [Conversation], or `null` on failure.
     */
    suspend fun createConversation(participantIds: List<String>): Conversation?
}
