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
            return flow { emit(emptyList()) }
        }

        return auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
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
                        emit(emptyList())
                    }
                }
            }
        }
    }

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
