package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * Conversation model. Maps to the `conversations` table in Supabase.
 *
 * The [participants] and [lastMessage] fields are populated via joins.
 */
@Serializable
data class Conversation(
    val id: String,
    val lastMessageAt: String? = null,
    val createdAt: String? = null,
    val participants: List<ConversationParticipant> = emptyList(),
    val lastMessage: Message? = null,
)

/**
 * A participant in a conversation. Derived from the `conversation_participants` table.
 */
@Serializable
data class ConversationParticipant(
    val userId: String,
    val fullName: String? = null,
    val avatarUrl: String? = null,
    val role: String? = null,
)
