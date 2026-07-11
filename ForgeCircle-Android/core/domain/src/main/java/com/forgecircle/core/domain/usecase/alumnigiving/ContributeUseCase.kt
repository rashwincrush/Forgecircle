package com.forgecircle.core.domain.usecase.alumnigiving

import com.forgecircle.core.domain.model.GivingContribution
import com.forgecircle.core.domain.repository.AlumniGivingRepository

/**
 * Use case for making a contribution to a campaign (or a general contribution).
 */
class ContributeUseCase(
    private val alumniGivingRepository: AlumniGivingRepository,
) {
    suspend operator fun invoke(
        campaignId: String?,
        amount: Double,
        currency: String = "INR",
        isRecurring: Boolean = false,
        recurringFrequency: String? = null,
    ): GivingContribution? = alumniGivingRepository.contribute(
        campaignId = campaignId,
        amount = amount,
        currency = currency,
        isRecurring = isRecurring,
        recurringFrequency = recurringFrequency,
    )
}
