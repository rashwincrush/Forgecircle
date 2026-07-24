package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.data.model.EventRsvpEntity
import com.forgecircle.core.domain.model.Event
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.EventRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [EventRepository] backed by Supabase.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@Singleton
class EventRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : EventRepository {

    override suspend fun getEvents(offset: Int, limit: Int): PaginatedResult<Event> {
        return try {
            val results = postgrest
                .from("events")
                .select {
                    filter {
                        eq("is_published", true)
                        eq("is_approved", true)
                        eq("is_rejected", false)
                    }
                    order("start_date", Order.DESCENDING)
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<Event>()

            PaginatedResult(
                items = results,
                totalCount = results.size,
                hasMore = results.size == limit,
                nextOffset = if (results.size == limit) offset + limit else null,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to load events")
            PaginatedResult(emptyList(), 0, false)
        }
    }

    override fun getEventsStream(): Flow<List<Event>> = flow {
        try {
            val results = postgrest
                .from("events")
                .select {
                    filter {
                        eq("is_published", true)
                        eq("is_approved", true)
                        eq("is_rejected", false)
                    }
                    order("start_date", Order.DESCENDING)
                }
                .decodeList<Event>()
            emit(results)
        } catch (e: Exception) {
            Timber.e(e, "Failed to load events stream")
            emit(emptyList())
        }
    }

    override suspend fun getEvent(id: String): Event? {
        return try {
            postgrest
                .from("events")
                .select {
                    filter {
                        eq("id", id)
                    }
                }
                .decodeSingleOrNull<Event>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load event")
            null
        }
    }

    override suspend fun createEvent(event: Event): Event? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val base = postgrest
                .serializer
                .encodeToJsonElement(event)
                .jsonObject
                .filterKeys { it != "id" && it != "created_at" && it != "updated_at" }
                .toMutableMap()
            base["created_by"] = currentUserId.toJsonElement()
            base["is_published"] = true.toJsonElement()
            base["is_public"] = true.toJsonElement()

            postgrest
                .from("events")
                .insert(JsonObject(base)) {
                    select()
                }
                .decodeSingleOrNull<Event>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to create event")
            null
        }
    }

    override suspend fun rsvpEvent(eventId: String, status: String): Boolean {
        val currentUserId = auth.currentUserOrNull()?.id ?: return false
        return try {
            val body = JsonObject(
                mapOf(
                    "event_id" to eventId.toJsonElement(),
                    "user_id" to currentUserId.toJsonElement(),
                    "attendance_status" to status.toJsonElement(),
                ),
            )
            postgrest
                .from("event_rsvps")
                .upsert(body) {
                    onConflict = "event_id, user_id"
                    select()
                }
            true
        } catch (e: Exception) {
            Timber.e(e, "Failed to RSVP to event")
            false
        }
    }

    override fun getMyRegistrations(): Flow<List<Event>> =
        auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
            } else {
                flow {
                    try {
                        val rsvps = postgrest
                            .from("event_rsvps")
                            .select {
                                filter {
                                    eq("user_id", userId)
                                    isIn(
                                        "attendance_status",
                                        listOf("going", "interested", "attending"),
                                    )
                                }
                            }
                            .decodeList<EventRsvpEntity>()

                        val eventIds = rsvps.map { it.eventId }.distinct()
                        if (eventIds.isEmpty()) {
                            emit(emptyList())
                            return@flow
                        }

                        val events = postgrest
                            .from("events")
                            .select {
                                filter {
                                    isIn("id", eventIds)
                                }
                            }
                            .decodeList<Event>()
                        emit(events)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load my event registrations")
                        emit(emptyList())
                    }
                }
            }
        }
}
