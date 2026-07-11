package com.forgecircle.core.domain.usecase.placement

import com.forgecircle.core.domain.model.StudentPlacementProfile
import com.forgecircle.core.domain.repository.PlacementRepository

/**
 * Use case for applying to a placement drive.
 */
class ApplyToDriveUseCase(
    private val placementRepository: PlacementRepository,
) {
    suspend operator fun invoke(driveId: String, resumeUrl: String? = null): StudentPlacementProfile? =
        placementRepository.applyToDrive(driveId, resumeUrl)
}
