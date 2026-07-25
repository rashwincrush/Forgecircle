package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.database.dao.MessageDao
import com.forgecircle.core.database.entity.MessageEntity
import com.forgecircle.core.domain.model.Conversation
import com.forgecircle.core.domain.model.ConversationParticipant
import com.forgecircle.core.domain.model.Message
import com.forgecircle.core.domain.repository.MessageRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.launch
import kotlinx.serialization.json.JsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [MessageRepository] backed by Supabase.
 *
 * Uses `conversations`, `conversation_participants`, and `messages` tables.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@Singleton
class MessageRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
    private val messageDao: MessageDao,
) : MessageRepository {

    override fun getConversations(): Flow<List<Conversation>> {
        if (auth.currentUserOrNull() == null) {
            return flow { emit(mockConversationsData()) }
        }

        return auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(mockConversationsData()) }
            } else {
                flow {
                    try {
                        val results = postgrest
                            .from("conversations")
                            .select {
                                filter {
                                    or {
                                        eq("participant_1", userId)
                                        eq("participant_2", userId)
                                    }
                                }
                                order("last_message_at", Order.DESCENDING)
                            }
                            .decodeList<Conversation>()
                        emit(results)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load conversations")
                        emit(mockConversationsData())
                    }
                }
            }
        }
    }

    private fun mockConversationsData(): List<Conversation> = listOf(
        Conversation(
            id = "1a2b3c4d-5e6f-7a8b-9c0d-1e2f3a4b5c6d",
            lastMessageAt = "2026-07-25T09:30:00Z",
            createdAt = "2026-06-15T12:00:00Z",
            participants = listOf(
                ConversationParticipant(
                    userId = "a1b2c3d4-e5f6-7a8b-9c0d-1e2f3a4b5c6e",
                    fullName = "Aarav Mehta",
                    role = "alumni",
                ),
                ConversationParticipant(
                    userId = "b2c3d4e5-f6a7-8b9c-0d1e-2f3a4b5c6d7e",
                    fullName = "Vivaan Iyer",
                    role = "student",
                ),
            ),
            lastMessage = Message(
                id = "c3d4e5f6-a7b8-9c0d-1e2f-3a4b5c6d7e8f",
                conversationId = "1a2b3c4d-5e6f-7a8b-9c0d-1e2f3a4b5c6d",
                senderId = "a1b2c3d4-e5f6-7a8b-9c0d-1e2f3a4b5c6e",
                senderName = "Aarav Mehta",
                content = "Are you attending the alumni mixer next week? I'd love to catch up.",
                createdAt = "2026-07-25T09:30:00Z",
            ),
        ),
        Conversation(
            id = "d4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a",
            lastMessageAt = "2026-07-25T09:15:00Z",
            createdAt = "2026-05-22T10:30:00Z",
            participants = listOf(
                ConversationParticipant(
                    userId = "e5f6a7b8-c9d0-1e2f-3a4b-5c6d7e8f9a0b",
                    fullName = "Diya Krishnan",
                    role = "alumni",
                ),
                ConversationParticipant(
                    userId = "f6a7b8c9-d0e1-2f3a-4b5c-6d7e8f9a0b1c",
                    fullName = "Rohan Shah",
                    role = "student",
                ),
            ),
            lastMessage = Message(
                id = "a7b8c9d0-e1f2-3a4b-5c6d-7e8f9a0b1c2d",
                conversationId = "d4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a",
                senderId = "f6a7b8c9-d0e1-2f3a-4b5c-6d7e8f9a0b1c",
                senderName = "Rohan Shah",
                content = "Thanks for the resume feedback! I updated it last night.",
                createdAt = "2026-07-25T09:15:00Z",
            ),
        ),
        Conversation(
            id = "b8c9d0e1-f2a3-4b5c-6d7e-8f9a0b1c2d3e",
            lastMessageAt = "2026-07-24T18:45:00Z",
            createdAt = "2026-04-10T09:15:00Z",
            participants = listOf(
                ConversationParticipant(
                    userId = "c9d0e1f2-a3b4-5c6d-7e8f-9a0b1c2d3e4f",
                    fullName = "Aditya Verma",
                    role = "alumni",
                ),
                ConversationParticipant(
                    userId = "d0e1f2a3-b4c5-6d7e-8f9a-0b1c2d3e4f5a",
                    fullName = "Neha Patel",
                    role = "student",
                ),
            ),
            lastMessage = Message(
                id = "e1f2a3b4-c5d6-7e8f-9a0b-1c2d3e4f5a6b",
                conversationId = "b8c9d0e1-f2a3-4b5c-6d7e-8f9a0b1c2d3e",
                senderId = "c9d0e1f2-a3b4-5c6d-7e8f-9a0b1c2d3e4f",
                senderName = "Aditya Verma",
                content = "Let's schedule the mock interview for Saturday morning.",
                createdAt = "2026-07-24T18:45:00Z",
            ),
        ),
        Conversation(
            id = "f2a3b4c5-d6e7-8f9a-0b1c-2d3e4f5a6b7c",
            lastMessageAt = "2026-07-24T14:20:00Z",
            createdAt = "2026-03-18T16:45:00Z",
            participants = listOf(
                ConversationParticipant(
                    userId = "a3b4c5d6-e7f8-9a0b-1c2d-3e4f5a6b7c8d",
                    fullName = "Priya Nair",
                    role = "alumni",
                ),
                ConversationParticipant(
                    userId = "b4c5d6e7-f8a9-0b1c-2d3e-4f5a6b7c8d9e",
                    fullName = "Arjun Rao",
                    role = "student",
                ),
            ),
            lastMessage = Message(
                id = "c5d6e7f8-a9b0-1c2d-3e4f-5a6b7c8d9e0f",
                conversationId = "f2a3b4c5-d6e7-8f9a-0b1c-2d3e4f5a6b7c",
                senderId = "a3b4c5d6-e7f8-9a0b-1c2d-3e4f5a6b7c8d",
                senderName = "Priya Nair",
                content = "The internship referral went through — good luck!",
                createdAt = "2026-07-24T14:20:00Z",
            ),
        ),
        Conversation(
            id = "d6e7f8a9-b0c1-2d3e-4f5a-6b7c8d9e0f1a",
            lastMessageAt = "2026-07-23T11:05:00Z",
            createdAt = "2026-02-28T08:00:00Z",
            participants = listOf(
                ConversationParticipant(
                    userId = "e7f8a9b0-c1d2-3e4f-5a6b-7c8d9e0f1a2b",
                    fullName = "Kavya Singh",
                    role = "alumni",
                ),
                ConversationParticipant(
                    userId = "f8a9b0c1-d2e3-4f5a-6b7c-8d9e0f1a2b3c",
                    fullName = "Rahul Menon",
                    role = "student",
                ),
            ),
            lastMessage = Message(
                id = "a9b0c1d2-e3f4-5a6b-7c8d-9e0f1a2b3c4d",
                conversationId = "d6e7f8a9-b0c1-2d3e-4f5a-6b7c8d9e0f1a",
                senderId = "f8a9b0c1-d2e3-4f5a-6b7c-8d9e0f1a2b3c",
                senderName = "Rahul Menon",
                content = "Can you share the slides from yesterday's workshop?",
                createdAt = "2026-07-23T11:05:00Z",
            ),
        ),
        Conversation(
            id = "b0c1d2e3-f4a5-6b7c-8d9e-0f1a2b3c4d5e",
            lastMessageAt = "2026-07-22T16:50:00Z",
            createdAt = "2026-01-30T14:20:00Z",
            participants = listOf(
                ConversationParticipant(
                    userId = "c1d2e3f4-a5b6-7c8d-9e0f-1a2b3c4d5e6f",
                    fullName = "Ananya Gupta",
                    role = "alumni",
                ),
                ConversationParticipant(
                    userId = "d2e3f4a5-b6c7-8d9e-0f1a-2b3c4d5e6f7a",
                    fullName = "Karthik Nair",
                    role = "student",
                ),
            ),
            lastMessage = Message(
                id = "e3f4a5b6-c7d8-9e0f-1a2b-3c4d5e6f7a8b",
                conversationId = "b0c1d2e3-f4a5-6b7c-8d9e-0f1a2b3c4d5e",
                senderId = "c1d2e3f4-a5b6-7c8d-9e0f-1a2b3c4d5e6f",
                senderName = "Ananya Gupta",
                content = "Great chatting about career pivots. I'll send you the book list.",
                createdAt = "2026-07-22T16:50:00Z",
            ),
        ),
        Conversation(
            id = "f4a5b6c7-d8e9-0f1a-2b3c-4d5e6f7a8b9c",
            lastMessageAt = "2026-07-21T08:30:00Z",
            createdAt = "2026-01-12T11:10:00Z",
            participants = listOf(
                ConversationParticipant(
                    userId = "a5b6c7d8-e9f0-1a2b-3c4d-5e6f7a8b9c0d",
                    fullName = "Siddharth Menon",
                    role = "alumni",
                ),
                ConversationParticipant(
                    userId = "b6c7d8e9-f0a1-2b3c-4d5e-6f7a8b9c0d1e",
                    fullName = "Isha Reddy",
                    role = "student",
                ),
            ),
            lastMessage = Message(
                id = "c7d8e9f0-a1b2-3c4d-5e6f-7a8b9c0d1e2f",
                conversationId = "f4a5b6c7-d8e9-0f1a-2b3c-4d5e6f7a8b9c",
                senderId = "a5b6c7d8-e9f0-1a2b-3c4d-5e6f7a8b9c0d",
                senderName = "Siddharth Menon",
                content = "Welcome to the network! Feel free to ask questions.",
                createdAt = "2026-07-21T08:30:00Z",
            ),
        ),
        Conversation(
            id = "d8e9f0a1-b2c3-4d5e-6f7a-8b9c0d1e2f3a",
            lastMessageAt = "2026-07-20T19:10:00Z",
            createdAt = "2025-12-05T07:50:00Z",
            participants = listOf(
                ConversationParticipant(
                    userId = "e9f0a1b2-c3d4-5e6f-7a8b-9c0d1e2f3a4b",
                    fullName = "Riya Desai",
                    role = "alumni",
                ),
                ConversationParticipant(
                    userId = "f0a1b2c3-d4e5-6f7a-8b9c-0d1e2f3a4b5c",
                    fullName = "Akash Bhat",
                    role = "student",
                ),
            ),
            lastMessage = Message(
                id = "1b2c3d4e-5f6a-7b8c-9d0e-1f2a3b4c5d6e",
                conversationId = "d8e9f0a1-b2c3-4d5e-6f7a-8b9c0d1e2f3a",
                senderId = "e9f0a1b2-c3d4-5e6f-7a8b-9c0d1e2f3a4b",
                senderName = "Riya Desai",
                content = "Your portfolio looks solid. Let's refine the case study section.",
                createdAt = "2026-07-20T19:10:00Z",
            ),
        ),
    )

    private fun MessageEntity.toDomain(): Message = Message(
        id = id,
        conversationId = conversationId,
        senderId = senderId,
        content = content,
        senderName = null,
        senderAvatarUrl = null,
        createdAt = createdAt.takeIf { it > 0 }?.let { java.time.Instant.ofEpochMilli(it).toString() },
        isRead = isRead,
    )

    private fun Message.toEntity(): MessageEntity = MessageEntity(
        id = id,
        conversationId = conversationId,
        senderId = senderId,
        content = content,
        createdAt = createdAt?.let { runCatching { java.time.Instant.parse(it).toEpochMilli() }.getOrDefault(0L) } ?: 0L,
        isRead = isRead,
        cachedAt = System.currentTimeMillis(),
    )

    override fun getMessages(conversationId: String): Flow<List<Message>> = callbackFlow {
        val refreshJob = launch { refreshMessages(conversationId) }

        messageDao.observeByConversation(conversationId)
            .map { entities -> entities.map { it.toDomain() } }
            .collect { messages ->
                send(messages)
            }

        awaitClose { refreshJob.cancel() }
    }

    private suspend fun refreshMessages(conversationId: String) {
        try {
            val results = postgrest
                .from("messages")
                .select {
                    filter {
                        eq("conversation_id", conversationId)
                    }
                    order("created_at", Order.ASCENDING)
                }
                .decodeList<Message>()
            messageDao.upsertAll(results.map { it.toEntity() })
            Timber.d("Cached ${results.size} messages for conversation $conversationId")
        } catch (e: Exception) {
            Timber.e(e, "Failed to refresh messages for conversation $conversationId")
        }
    }

    override suspend fun sendMessage(conversationId: String, content: String): Message? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val body = JsonObject(
                mapOf(
                    "conversation_id" to conversationId.toJsonElement(),
                    "sender_id" to currentUserId.toJsonElement(),
                    "content" to content.toJsonElement(),
                ),
            )
            postgrest
                .from("messages")
                .insert(body) {
                    select()
                }
                .decodeSingleOrNull<Message>()
                ?.also { message ->
                    try {
                        messageDao.upsert(message.toEntity())
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to cache sent message")
                    }
                }
        } catch (e: Exception) {
            Timber.e(e, "Failed to send message")
            null
        }
    }

    override suspend fun createConversation(participantIds: List<String>): Conversation? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        val allParticipants = (participantIds + currentUserId).distinct()
        if (allParticipants.size < 2) return null
        return try {
            val body = JsonObject(
                mapOf(
                    "participant_1" to allParticipants[0].toJsonElement(),
                    "participant_2" to allParticipants[1].toJsonElement(),
                ),
            )
            postgrest
                .from("conversations")
                .insert(body) {
                    select()
                }
                .decodeSingleOrNull<Conversation>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to create conversation")
            null
        }
    }
}
