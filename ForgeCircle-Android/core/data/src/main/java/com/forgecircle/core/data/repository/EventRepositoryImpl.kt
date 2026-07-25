package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.database.dao.EventDao
import com.forgecircle.core.database.entity.EventEntity
import com.forgecircle.core.data.model.EventRsvpEntity
import com.forgecircle.core.domain.model.Event
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.EventRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.encodeToJsonElement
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
    private val eventDao: EventDao,
) : EventRepository {

    private val json = Json { ignoreUnknownKeys = true }

    private fun mockEventsData(): List<Event> = listOf(
        Event(
            id = "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11",
            title = "Homecoming Weekend 2025",
            description = "A full weekend of reunions, campus tours, and the annual alumni dinner under the stars.",
            eventDate = "2025-10-10T18:00:00Z",
            endDate = "2025-10-12T22:00:00Z",
            location = "Stanford, CA",
            isVirtual = false,
            capacity = 500,
            createdBy = "debug-user-id",
            isApproved = true,
        ),
        Event(
            id = "b1ffcdaa-ad1c-5f09-cc7e-7ccace491b22",
            title = "Tech Alumni Networking Night",
            description = "Meet fellow alumni in tech for an evening of lightning talks, demos, and networking.",
            eventDate = "2025-11-05T19:00:00Z",
            location = "San Francisco, CA",
            isVirtual = false,
            capacity = 150,
            createdBy = "debug-user-id",
            isApproved = true,
        ),
        Event(
            id = "c200debb-be2d-601a-dd8f-8ddbdf5a2c33",
            title = "Young Alumni Brunch",
            description = "Casual brunch for graduates from the last ten years to reconnect and share updates.",
            eventDate = "2025-12-14T11:00:00Z",
            location = "New York, NY",
            isVirtual = false,
            capacity = 80,
            createdBy = "debug-user-id",
            isApproved = true,
        ),
        Event(
            id = "d311fccc-cf3e-712b-ee90-9eecef6b3d44",
            title = "Virtual Fireside Chat with CEO",
            description = "Join an intimate online conversation with a Fortune 500 alum about leadership and career pivots.",
            eventDate = "2026-01-22T17:00:00Z",
            location = "Online",
            isVirtual = true,
            meetingUrl = "https://zoom.us/j/mockfireside",
            capacity = 300,
            createdBy = "debug-user-id",
            isApproved = true,
        ),
        Event(
            id = "e422addd-df4e-823c-ff01-0ffd0e7c4e55",
            title = "Spring Career Fair",
            description = "Connect with recruiters and alumni-led companies hiring for spring and summer roles.",
            eventDate = "2026-02-25T13:00:00Z",
            location = "Boston, MA",
            isVirtual = false,
            capacity = 250,
            createdBy = "debug-user-id",
            isApproved = true,
        ),
        Event(
            id = "f533beee-ea5f-934d-aa12-1aae1f8d5f66",
            title = "Alumni Mentor Mixer",
            description = "Speed-mentoring event pairing experienced alumni with current students and recent grads.",
            eventDate = "2026-03-18T18:30:00Z",
            location = "Austin, TX",
            isVirtual = false,
            capacity = 120,
            createdBy = "debug-user-id",
            isApproved = true,
        ),
        Event(
            id = "a644bfff-ab6c-a45e-bb23-2bbe2a9e6a77",
            title = "Class of 2015 Ten-Year Reunion",
            description = "Celebrate a decade since graduation with dinner, drinks, and reminiscing with classmates.",
            eventDate = "2026-04-30T19:00:00Z",
            location = "Chicago, IL",
            isVirtual = false,
            capacity = 200,
            createdBy = "debug-user-id",
            isApproved = true,
        ),
        Event(
            id = "b755c000-bc7a-b56f-cc34-3ccd3b0f7c88",
            title = "Global Volunteer Day",
            description = "Alumni around the world join local service projects to give back to their communities.",
            eventDate = "2026-05-15T09:00:00Z",
            location = "Multiple Locations",
            isVirtual = false,
            capacity = 1000,
            createdBy = "debug-user-id",
            isApproved = true,
        ),
    )

    private fun EventEntity.toDomain(): Event = Event(
        id = id,
        title = title,
        description = null,
        eventDate = eventDate.takeIf { it > 0 }?.let { java.time.Instant.ofEpochMilli(it).toString() },
        endDate = null,
        location = location,
        isVirtual = isVirtual,
        meetingUrl = null,
        imageUrl = null,
        capacity = null,
        createdBy = null,
        isApproved = true,
        createdAt = null,
    )

    private fun Event.toEntity(): EventEntity = EventEntity(
        id = id,
        title = title,
        eventDate = eventDate?.let { runCatching { java.time.Instant.parse(it).toEpochMilli() }.getOrDefault(0L) } ?: 0L,
        location = location,
        isVirtual = isVirtual,
        cachedAt = System.currentTimeMillis(),
    )

    private suspend fun fallbackEvents(): PaginatedResult<Event> {
        val cached = eventDao.getAll().map { it.toDomain() }
        return if (cached.isNotEmpty()) {
            PaginatedResult(cached, cached.size, false)
        } else {
            PaginatedResult(mockEventsData(), mockEventsData().size, false)
        }
    }

    private suspend fun cacheEvents(events: List<Event>) {
        try {
            eventDao.upsertAll(events.map { it.toEntity() })
        } catch (e: Exception) {
            Timber.e(e, "Failed to cache events")
        }
    }

    override suspend fun getEvents(offset: Int, limit: Int): PaginatedResult<Event> {
        if (auth.currentUserOrNull() == null) return fallbackEvents()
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

            cacheEvents(results)
            PaginatedResult(
                items = results,
                totalCount = results.size,
                hasMore = results.size == limit,
                nextOffset = if (results.size == limit) offset + limit else null,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to load events")
            fallbackEvents()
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
                ?.also { cacheEvents(listOf(it)) }
        } catch (e: Exception) {
            Timber.e(e, "Failed to load event")
            eventDao.getById(id)?.toDomain()
        }
    }

    override suspend fun createEvent(event: Event): Event? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val base = json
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
