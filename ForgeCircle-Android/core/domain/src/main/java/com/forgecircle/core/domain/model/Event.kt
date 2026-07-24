package com.forgecircle.core.domain.model

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/**
 * Event model. Maps to the `events` table in Supabase.
 */
@Serializable
data class Event(
    val id: String,
    val title: String,
    val description: String? = null,
    @SerialName("start_date")
    val eventDate: String? = null,
    @SerialName("end_date")
    val endDate: String? = null,
    val location: String? = null,
    val isVirtual: Boolean = false,
    @SerialName("virtual_link")
    val meetingUrl: String? = null,
    @SerialName("featured_image_url")
    val imageUrl: String? = null,
    @SerialName("max_attendees")
    val capacity: Int? = null,
    val createdBy: String? = null,
    val isApproved: Boolean = true,
    val createdAt: String? = null,
)
