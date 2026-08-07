package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.domain.model.MentorAvailability
import com.forgecircle.core.domain.model.MentorshipRelationship
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.MentorshipRepository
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
 * Data-layer implementation of [MentorshipRepository] backed by Supabase.
 *
 * Uses `mentorship_requests` for request lifecycle, `mentorship_relationships`
 * for active pairings, `mentor_availability` for slots, and `profiles` for
 * mentor discovery.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@Singleton
class MentorshipRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : MentorshipRepository {

    override suspend fun findMentors(
        query: String?,
        expertiseAreas: List<String>,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Profile> {
        val trimmed = query?.trim().orEmpty()
        val likePattern = "%$trimmed%"
        return try {
            val results = postgrest
                .from("profiles")
                .select {
                    filter {
                        eq("is_mentor", true)
                        eq("approval_status", "approved")
                        if (trimmed.isNotBlank()) {
                            or {
                                ilike("full_name", likePattern)
                                ilike("headline", likePattern)
                                ilike("expertise_areas", likePattern)
                            }
                        }
                    }
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<Profile>()

            PaginatedResult(
                items = results,
                totalCount = results.size,
                hasMore = results.size == limit,
                nextOffset = if (results.size == limit) offset + limit else null,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to find mentors")
            PaginatedResult(emptyList(), 0, false)
        }
    }

    override suspend fun sendRequest(mentorId: String, message: String): MentorshipRelationship? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val body = JsonObject(
                mapOf(
                    "mentor_id" to mentorId.toJsonElement(),
                    "mentee_id" to currentUserId.toJsonElement(),
                    "status" to "pending".toJsonElement(),
                    "message" to message.toJsonElement(),
                ),
            )
            postgrest
                .from("mentorship_requests")
                .insert(body) {
                    select()
                }
                .decodeSingleOrNull<MentorshipRelationship>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to send mentorship request")
            null
        }
    }

    override fun getMyRequests(): Flow<List<MentorshipRelationship>> =
        auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
            } else {
                flow {
                    try {
                        val results = postgrest
                            .from("mentorship_requests")
                            .select {
                                filter {
                                    eq("mentee_id", userId)
                                }
                                order("created_at", Order.DESCENDING)
                            }
                            .decodeList<MentorshipRelationship>()
                        emit(results)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load my mentorship requests")
                        emit(emptyList())
                    }
                }
            }
        }

    override fun getRequestsToMe(): Flow<List<MentorshipRelationship>> {
        if (auth.currentUserOrNull() == null) {
            return flow { emit(emptyList()) }
        }
        return auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
            } else {
                flow {
                    try {
                        val results = postgrest
                            .from("mentorship_requests")
                            .select {
                                filter {
                                    eq("mentor_id", userId)
                                }
                                order("created_at", Order.DESCENDING)
                            }
                            .decodeList<MentorshipRelationship>()
                        emit(results)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load incoming mentorship requests")
                        emit(emptyList())
                    }
                }
            }
        }
    }

    override suspend fun acceptRequest(requestId: String): MentorshipRelationship? {
        return try {
            postgrest
                .from("mentorship_requests")
                .update({
                    set("status", "accepted")
                    set("responded_at", "now()")
                }) {
                    filter {
                        eq("id", requestId)
                    }
                    select()
                }
                .decodeSingleOrNull<MentorshipRelationship>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to accept mentorship request")
            null
        }
    }

    override suspend fun rejectRequest(requestId: String): Boolean {
        return try {
            postgrest
                .from("mentorship_requests")
                .update({
                    set("status", "rejected")
                    set("responded_at", "now()")
                }) {
                    filter {
                        eq("id", requestId)
                    }
                }
            true
        } catch (e: Exception) {
            Timber.e(e, "Failed to reject mentorship request")
            false
        }
    }

    override suspend fun getMentorAvailability(mentorId: String): List<MentorAvailability> {
        return try {
            postgrest
                .from("mentor_availability")
                .select {
                    filter {
                        eq("mentor_id", mentorId)
                        eq("is_booked", false)
                    }
                }
                .decodeList<MentorAvailability>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load mentor availability")
            emptyList()
        }
    }

}
