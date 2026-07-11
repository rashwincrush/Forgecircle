package com.forgecircle.core.domain.usecase.mentorship

import com.forgecircle.core.domain.model.MentorshipRelationship
import com.forgecircle.core.domain.repository.MentorshipRepository

/**
 * Use case for sending a mentorship request to a mentor.
 */
class SendMentorshipRequestUseCase(
    private val mentorshipRepository: MentorshipRepository,
) {
    suspend operator fun invoke(mentorId: String, message: String): MentorshipRelationship? =
        mentorshipRepository.sendRequest(mentorId, message)
}
