package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.MentorAvailability
import com.forgecircle.core.domain.model.MentorshipRelationship
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import kotlinx.coroutines.flow.Flow

/**
 * Repository for mentorship relationships and mentor discovery.
 */
interface MentorshipRepository {

    /**
     * Find available mentors.
     * @param query Optional search term (expertise area, name, etc.)
     * @param expertiseAreas Optional list of expertise areas to filter by.
     * @param offset Pagination offset.
     * @param limit Maximum number of results.
     */
    suspend fun findMentors(
        query: String? = null,
        expertiseAreas: List<String> = emptyList(),
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<Profile>

    /**
     * Send a mentorship request to a mentor.
     * @return The created [MentorshipRelationship], or `null` on failure.
     */
    suspend fun sendRequest(mentorId: String, message: String): MentorshipRelationship?

    /**
     * Get mentorship requests sent by the current user as a reactive stream.
     */
    fun getMyRequests(): Flow<List<MentorshipRelationship>>

    /**
     * Get mentorship requests received by the current user (as a mentor)
     * as a reactive stream.
     */
    fun getRequestsToMe(): Flow<List<MentorshipRelationship>>

    /**
     * Accept a pending mentorship request.
     * @return The updated [MentorshipRelationship], or `null` on failure.
     */
    suspend fun acceptRequest(requestId: String): MentorshipRelationship?

    /**
     * Reject a pending mentorship request.
     * @return `true` on success.
     */
    suspend fun rejectRequest(requestId: String): Boolean

    /**
     * Get the availability slots for a mentor.
     */
    suspend fun getMentorAvailability(mentorId: String): List<MentorAvailability>
}
