package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * Mentorship relationship model. Maps to the `mentorship_relationships` table.
 *
 * The [status] field can be:
 * `pending`, `accepted`, `active`, `completed`, `cancelled`, `rejected`.
 *
 * The [mentor] and [mentee] fields are populated via Supabase joins.
 */
@Serializable
data class MentorshipRelationship(
    val id: String,
    val mentorId: String,
    val menteeId: String,
    val status: String = "pending",
    val message: String? = null,
    val createdAt: String? = null,
    val updatedAt: String? = null,
    val mentor: Profile? = null,
    val mentee: Profile? = null,
)

/**
 * Mentor availability slot. Maps to the `mentor_availability` table.
 *
 * [dayOfWeek] follows ISO-8601: 1 = Monday, 7 = Sunday.
 * [startTime] and [endTime] are stored as `HH:mm` strings.
 */
@Serializable
data class MentorAvailability(
    val id: String,
    val mentorId: String,
    val dayOfWeek: Int,
    val startTime: String,
    val endTime: String,
    val isRecurring: Boolean = true,
)
