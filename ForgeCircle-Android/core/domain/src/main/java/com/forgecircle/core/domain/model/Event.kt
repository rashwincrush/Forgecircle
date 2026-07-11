package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * Event model. Maps to the `events` table in Supabase.
 */
@Serializable
data class Event(
    val id: String,
    val title: String,
    val description: String? = null,
    val eventDate: String? = null,
    val endDate: String? = null,
    val location: String? = null,
    val isVirtual: Boolean = false,
    val meetingUrl: String? = null,
    val imageUrl: String? = null,
    val capacity: Int? = null,
    val createdBy: String? = null,
    val isApproved: Boolean = true,
    val createdAt: String? = null,
)
