package com.forgecircle.core.domain.usecase.events

import com.forgecircle.core.domain.repository.EventRepository

/**
 * Use case for RSVPing to an event.
 */
class RsvpEventUseCase(
    private val eventRepository: EventRepository,
) {
    suspend operator fun invoke(eventId: String, status: String): Boolean =
        eventRepository.rsvpEvent(eventId, status)
}
