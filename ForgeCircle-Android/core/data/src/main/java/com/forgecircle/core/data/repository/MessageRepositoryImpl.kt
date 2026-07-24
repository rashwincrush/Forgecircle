package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.domain.model.Conversation
import com.forgecircle.core.domain.model.ConversationParticipant
import com.forgecircle.core.domain.model.Message
import com.forgecircle.core.domain.repository.MessageRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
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
) : MessageRepository {

    override fun getConversations(): Flow<List<Conversation>> =
        auth.sessionStatus.flatMapLatest { status ->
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

    override fun getMessages(conversationId: String): Flow<List<Message>> = flow {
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
            emit(results)
        } catch (e: Exception) {
            Timber.e(e, "Failed to load messages")
            emit(emptyList())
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
