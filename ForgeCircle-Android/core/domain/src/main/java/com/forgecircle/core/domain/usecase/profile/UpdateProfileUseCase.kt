package com.forgecircle.core.domain.usecase.profile

import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.ProfileRepository

/**
 * Use case for updating the current user's profile.
 */
class UpdateProfileUseCase(
    private val profileRepository: ProfileRepository,
) {
    suspend operator fun invoke(updates: Map<String, Any?>): Profile? =
        profileRepository.updateProfile(updates)
}
