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

    override suspend fun getCampaigns(offset: Int, limit: Int): PaginatedResult<GivingCampaign> {
        if (auth.currentUserOrNull() == null) {
            return PaginatedResult(items = emptyList(), totalCount = 0, hasMore = false)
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
            PaginatedResult(items = emptyList(), totalCount = 0, hasMore = false)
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
