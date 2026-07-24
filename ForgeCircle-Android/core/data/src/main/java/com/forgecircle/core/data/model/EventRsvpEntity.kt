package com.forgecircle.core.data.model

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/**
 * Internal entity mapping the `event_rsvps` table.
 */
@Serializable
internal data class EventRsvpEntity(
    val id: String? = null,
    @SerialName("event_id")
    val eventId: String,
    @SerialName("user_id")
    val userId: String,
    @SerialName("attendance_status")
    val attendanceStatus: String,
    @SerialName("created_at")
    val createdAt: String? = null,
)
