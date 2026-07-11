package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.Event
import com.forgecircle.core.domain.model.PaginatedResult
import kotlinx.coroutines.flow.Flow

/**
 * Repository for events and RSVPs.
 */
interface EventRepository {

    /**
     * Get a paginated list of approved events.
     * @param offset Pagination offset.
     * @param limit Maximum number of results.
     */
    suspend fun getEvents(offset: Int = 0, limit: Int = 20): PaginatedResult<Event>

    /** Get a reactive stream of events. */
    fun getEventsStream(): Flow<List<Event>>

    /** Fetch a single event by ID. */
    suspend fun getEvent(id: String): Event?

    /**
     * Create a new event.
     * @return The created [Event], or `null` on failure.
     */
    suspend fun createEvent(event: Event): Event?

    /**
     * RSVP to an event.
     * @param eventId The event ID.
     * @param status RSVP status (e.g. `going`, `interested`, `not_going`).
     * @return `true` on success.
     */
    suspend fun rsvpEvent(eventId: String, status: String): Boolean

    /**
     * Get the current user's event registrations as a reactive stream.
     */
    fun getMyRegistrations(): Flow<List<Event>>
}
