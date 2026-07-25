package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.domain.model.GivingCampaign
import com.forgecircle.core.domain.model.GivingContribution
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.AlumniGivingRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.serialization.json.JsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [AlumniGivingRepository] backed by Supabase.
 *
 * Uses `alumni_giving_items` for campaigns and `alumni_giving_contributions`
 * for contributions.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@Singleton
class AlumniGivingRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : AlumniGivingRepository {

    private fun mockGivingCampaigns(): List<GivingCampaign> = listOf(
        GivingCampaign(
            id = "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11",
            title = "Annual Alumni Scholarship Fund",
            description = "Help deserving students access quality education through need-based scholarships funded by alumni contributions.",
            targetAmount = 500000.0,
            raisedAmount = 342750.0,
            currency = "INR",
            imageUrl = null,
            isActive = true,
            startDate = "2026-01-01T00:00:00Z",
            endDate = "2026-12-31T23:59:59Z",
            createdAt = "2026-01-01T00:00:00Z",
        ),
        GivingCampaign(
            id = "8b7c7c2f-3b05-4b3c-be1b-d0ddcb2a0c66",
            title = "New Computer Lab Build",
            description = "Fund a modern computer lab with upgraded hardware and internet connectivity for student training.",
            targetAmount = 250000.0,
            raisedAmount = 87500.0,
            currency = "INR",
            imageUrl = null,
            isActive = true,
            startDate = "2026-02-15T00:00:00Z",
            endDate = "2026-08-15T23:59:59Z",
            createdAt = "2026-02-10T00:00:00Z",
        ),
        GivingCampaign(
            id = "33fd3ec6-3691-48db-a26c-6e9e849c10b8",
            title = "Sports Equipment Drive",
            description = "Support the annual sports meet by sponsoring equipment and kits for athletics, football, and basketball teams.",
            targetAmount = 100000.0,
            raisedAmount = 100000.0,
            currency = "INR",
            imageUrl = null,
            isActive = true,
            startDate = "2026-03-01T00:00:00Z",
            endDate = "2026-06-30T23:59:59Z",
            createdAt = "2026-02-28T00:00:00Z",
        ),
        GivingCampaign(
            id = "56889524-ca5b-4b3b-87ff-98fdc80a6e97",
            title = "Library Book Expansion",
            description = "Expand the campus library with new academic titles, journals, and digital subscriptions for all departments.",
            targetAmount = 150000.0,
            raisedAmount = 45000.0,
            currency = "INR",
            imageUrl = null,
            isActive = true,
            startDate = "2026-04-01T00:00:00Z",
            endDate = "2026-09-30T23:59:59Z",
            createdAt = "2026-03-28T00:00:00Z",
        ),
        GivingCampaign(
            id = "d04476eb-d42e-420f-8339-0dd8438d111a",
            title = "Faculty Research Grant",
            description = "Seed funding for alumni-sponsored faculty research projects across science, humanities, and engineering.",
            targetAmount = 750000.0,
            raisedAmount = 210000.0,
            currency = "INR",
            imageUrl = null,
            isActive = true,
            startDate = "2026-01-15T00:00:00Z",
            endDate = "2026-12-15T23:59:59Z",
            createdAt = "2026-01-10T00:00:00Z",
        ),
        GivingCampaign(
            id = "469bd8d7-65a7-4ef5-879a-242aecb9b38c",
            title = "Campus Green Initiative",
            description = "Contribute to solar panels, rainwater harvesting, and tree plantation drives for a sustainable campus.",
            targetAmount = 300000.0,
            raisedAmount = 125000.0,
            currency = "INR",
            imageUrl = null,
            isActive = true,
            startDate = "2026-05-01T00:00:00Z",
            endDate = "2026-11-30T23:59:59Z",
            createdAt = "2026-04-25T00:00:00Z",
        ),
        GivingCampaign(
            id = "552ad103-aafb-4c06-8ddd-c2a23acf6148",
            title = "Entrepreneurship Incubator",
            description = "Back student and alumni startups with mentorship, workspace, and early-stage grant support.",
            targetAmount = 600000.0,
            raisedAmount = 555000.0,
            currency = "INR",
            imageUrl = null,
            isActive = true,
            startDate = "2026-03-15T00:00:00Z",
            endDate = "2026-10-15T23:59:59Z",
            createdAt = "2026-03-10T00:00:00Z",
        ),
        GivingCampaign(
            id = "17593907-1396-4dcf-ac65-4177553c2fb6",
            title = "Healthcare & Wellness Camp",
            description = "Fund annual health check-ups, counselling sessions, and wellness workshops for students and staff.",
            targetAmount = 120000.0,
            raisedAmount = 67000.0,
            currency = "INR",
            imageUrl = null,
            isActive = true,
            startDate = "2026-06-01T00:00:00Z",
            endDate = "2026-09-01T23:59:59Z",
            createdAt = "2026-05-28T00:00:00Z",
        ),
    )

    override suspend fun getCampaigns(offset: Int, limit: Int): PaginatedResult<GivingCampaign> {
        if (auth.currentUserOrNull() == null) {
            val campaigns = mockGivingCampaigns()
            return PaginatedResult(items = campaigns, totalCount = campaigns.size, hasMore = false)
        }
        return try {
            val results = postgrest
                .from("alumni_giving_items")
                .select {
                    filter {
                        eq("status", "active")
                    }
                    order("created_at", Order.DESCENDING)
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<GivingCampaign>()

            PaginatedResult(
                items = results,
                totalCount = results.size,
                hasMore = results.size == limit,
                nextOffset = if (results.size == limit) offset + limit else null,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to load giving campaigns")
            val campaigns = mockGivingCampaigns()
            PaginatedResult(items = campaigns, totalCount = campaigns.size, hasMore = false)
        }
    }

    override fun getCampaignsStream(): Flow<List<GivingCampaign>> = flow {
        try {
            val results = postgrest
                .from("alumni_giving_items")
                .select {
                    filter {
                        eq("status", "active")
                    }
                    order("created_at", Order.DESCENDING)
                }
                .decodeList<GivingCampaign>()
            emit(results)
        } catch (e: Exception) {
            Timber.e(e, "Failed to load campaigns stream")
            emit(emptyList())
        }
    }

    override suspend fun getCampaign(id: String): GivingCampaign? {
        return try {
            postgrest
                .from("alumni_giving_items")
                .select {
                    filter {
                        eq("id", id)
                    }
                }
                .decodeSingleOrNull<GivingCampaign>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load campaign")
            null
        }
    }

    override fun getMyContributions(): Flow<List<GivingContribution>> =
        auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
            } else {
                flow {
                    try {
                        val results = postgrest
                            .from("alumni_giving_contributions")
                            .select {
                                filter {
                                    eq("contributor_id", userId)
                                }
                                order("submitted_at", Order.DESCENDING)
                            }
                            .decodeList<GivingContribution>()
                        emit(results)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load my contributions")
                        emit(emptyList())
                    }
                }
            }
        }

    override suspend fun getLeaderboard(limit: Int): List<GivingContribution> {
        return try {
            postgrest
                .from("alumni_giving_contributions")
                .select {
                    filter {
                        eq("status", "verified")
                    }
                    order("amount", Order.DESCENDING)
                    range(0..(limit - 1).toLong())
                }
                .decodeList<GivingContribution>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load giving leaderboard")
            emptyList()
        }
    }

    override suspend fun contribute(
        campaignId: String?,
        amount: Double,
        currency: String,
        isRecurring: Boolean,
        recurringFrequency: String?,
    ): GivingContribution? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val body = JsonObject(
                buildMap {
                    put("contributor_id", currentUserId.toJsonElement())
                    put("amount", amount.toJsonElement())
                    put("currency", currency.toJsonElement())
                    put("status", "pending".toJsonElement())
                    if (campaignId != null) {
                        put("giving_item_id", campaignId.toJsonElement())
                    }
                },
            )
            postgrest
                .from("alumni_giving_contributions")
                .insert(body) {
                    select()
                }
                .decodeSingleOrNull<GivingContribution>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to create contribution")
            null
        }
    }
}
