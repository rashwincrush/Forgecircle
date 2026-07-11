package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * Direct message model. Maps to the `messages` table in Supabase.
 */
@Serializable
data class Message(
    val id: String,
    val conversationId: String,
    val senderId: String,
    val content: String,
    val senderName: String? = null,
    val senderAvatarUrl: String? = null,
    val createdAt: String? = null,
    val isRead: Boolean = false,
)
