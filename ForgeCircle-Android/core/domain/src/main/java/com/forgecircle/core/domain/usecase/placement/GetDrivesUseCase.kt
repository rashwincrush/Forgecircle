package com.forgecircle.core.domain.usecase.placement

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.PlacementDrive
import com.forgecircle.core.domain.repository.PlacementRepository

/**
 * Use case for fetching a paginated list of placement drives.
 */
class GetDrivesUseCase(
    private val placementRepository: PlacementRepository,
) {
    suspend operator fun invoke(
        status: String? = null,
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<PlacementDrive> =
        placementRepository.getDrives(status, offset, limit)
}
