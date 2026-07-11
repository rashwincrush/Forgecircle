package com.forgecircle.core.domain.usecase.notifications

import com.forgecircle.core.domain.model.NotificationPreferences
import com.forgecircle.core.domain.repository.NotificationRepository

/**
 * Use case for updating the current user's notification preferences.
 */
class UpdateNotificationPreferencesUseCase(
    private val notificationRepository: NotificationRepository,
) {
    suspend operator fun invoke(preferences: NotificationPreferences): NotificationPreferences? =
        notificationRepository.updatePreferences(preferences)
}
