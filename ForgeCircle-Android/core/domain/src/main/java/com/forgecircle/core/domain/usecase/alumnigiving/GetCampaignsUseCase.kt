package com.forgecircle.core.domain.usecase.alumnigiving

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.GivingCampaign
import com.forgecircle.core.domain.repository.AlumniGivingRepository

/**
 * Use case for fetching a paginated list of active giving campaigns.
 */
class GetCampaignsUseCase(
    private val alumniGivingRepository: AlumniGivingRepository,
) {
    suspend operator fun invoke(offset: Int = 0, limit: Int = 20): PaginatedResult<GivingCampaign> =
        alumniGivingRepository.getCampaigns(offset, limit)
}
