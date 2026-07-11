package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * Notification item model. Maps to the `notifications` table in Supabase.
 *
 * The [type] field identifies the notification category (e.g. `job`, `event`,
 * `mentorship`, `group`, `message`).
 */
@Serializable
data class NotificationItem(
    val id: String,
    val userId: String,
    val type: String,
    val title: String,
    val body: String,
    val data: Map<String, String> = emptyMap(),
    val isRead: Boolean = false,
    val createdAt: String? = null,
)

/**
 * User notification preferences. Maps to the `notification_preferences` table.
 */
@Serializable
data class NotificationPreferences(
    val userId: String,
    val emailNotifications: Boolean = true,
    val pushNotifications: Boolean = true,
    val jobAlerts: Boolean = true,
    val eventReminders: Boolean = true,
    val mentorshipRequests: Boolean = true,
    val groupActivity: Boolean = true,
    val messageNotifications: Boolean = true,
)
