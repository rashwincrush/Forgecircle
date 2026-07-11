package com.forgecircle.core.domain.usecase.mentorship

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.MentorshipRepository

/**
 * Use case for finding available mentors.
 */
class FindMentorsUseCase(
    private val mentorshipRepository: MentorshipRepository,
) {
    suspend operator fun invoke(
        query: String? = null,
        expertiseAreas: List<String> = emptyList(),
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<Profile> =
        mentorshipRepository.findMentors(query, expertiseAreas, offset, limit)
}
