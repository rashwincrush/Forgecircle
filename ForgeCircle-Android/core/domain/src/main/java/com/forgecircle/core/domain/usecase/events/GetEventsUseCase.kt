package com.forgecircle.core.domain.usecase.events

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Event
import com.forgecircle.core.domain.repository.EventRepository

/**
 * Use case for fetching a paginated list of events.
 */
class GetEventsUseCase(
    private val eventRepository: EventRepository,
) {
    suspend operator fun invoke(offset: Int = 0, limit: Int = 20): PaginatedResult<Event> =
        eventRepository.getEvents(offset, limit)
}
