package com.forgecircle.core.domain.usecase.notifications

import com.forgecircle.core.domain.model.NotificationItem
import com.forgecircle.core.domain.repository.NotificationRepository
import kotlinx.coroutines.flow.Flow

/**
 * Use case for observing the current user's notifications.
 */
class GetNotificationsUseCase(
    private val notificationRepository: NotificationRepository,
) {
    operator fun invoke(): Flow<List<NotificationItem>> =
        notificationRepository.getNotifications()
}
