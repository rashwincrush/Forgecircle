package com.forgecircle.core.domain.usecase.profile

import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.ProfileRepository

/**
 * Use case for uploading a new avatar image and updating the profile.
 */
class UploadAvatarUseCase(
    private val profileRepository: ProfileRepository,
) {
    suspend operator fun invoke(bytes: ByteArray, mimeType: String): Profile? =
        profileRepository.uploadAvatar(bytes, mimeType)
}
