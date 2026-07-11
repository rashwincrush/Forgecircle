package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.GivingCampaign
import com.forgecircle.core.domain.model.GivingContribution
import com.forgecircle.core.domain.model.PaginatedResult
import kotlinx.coroutines.flow.Flow

/**
 * Repository for alumni giving (campaigns and contributions).
 */
interface AlumniGivingRepository {

    /**
     * Get a paginated list of active giving campaigns.
     * @param offset Pagination offset.
     * @param limit Maximum number of results.
     */
    suspend fun getCampaigns(offset: Int = 0, limit: Int = 20): PaginatedResult<GivingCampaign>

    /** Get a reactive stream of active campaigns. */
    fun getCampaignsStream(): Flow<List<GivingCampaign>>

    /** Fetch a single campaign by ID. */
    suspend fun getCampaign(id: String): GivingCampaign?

    /**
     * Get the current user's contributions as a reactive stream.
     */
    fun getMyContributions(): Flow<List<GivingContribution>>

    /**
     * Get the giving leaderboard (top contributors).
     * @param limit Maximum number of entries.
     */
    suspend fun getLeaderboard(limit: Int = 50): List<GivingContribution>

    /**
     * Make a contribution to a campaign (or a general contribution).
     * @param campaignId Target campaign ID, or `null` for a general contribution.
     * @param amount Contribution amount.
     * @param currency Currency code (e.g. `INR`).
     * @param isRecurring Whether this is a recurring contribution.
     * @param recurringFrequency Frequency if recurring (e.g. `monthly`, `yearly`).
     * @return The created [GivingContribution], or `null` on failure.
     */
    suspend fun contribute(
        campaignId: String?,
        amount: Double,
        currency: String = "INR",
        isRecurring: Boolean = false,
        recurringFrequency: String? = null,
    ): GivingContribution?
}
