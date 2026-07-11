package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.NotificationItem
import com.forgecircle.core.domain.model.NotificationPreferences
import kotlinx.coroutines.flow.Flow

/**
 * Repository for notifications and notification preferences.
 */
interface NotificationRepository {

    /**
     * Get the current user's notifications as a reactive stream.
     */
    fun getNotifications(): Flow<List<NotificationItem>>

    /**
     * Get the count of unread notifications as a reactive stream.
     */
    fun getUnreadCount(): Flow<Int>

    /**
     * Mark a single notification as read.
     * @return `true` on success.
     */
    suspend fun markAsRead(notificationId: String): Boolean

    /**
     * Mark all notifications as read.
     * @return `true` on success.
     */
    suspend fun markAllAsRead(): Boolean

    /**
     * Get the current user's notification preferences.
     */
    suspend fun getPreferences(): NotificationPreferences?

    /**
     * Update the current user's notification preferences.
     * @return The updated [NotificationPreferences], or `null` on failure.
     */
    suspend fun updatePreferences(preferences: NotificationPreferences): NotificationPreferences?
}
