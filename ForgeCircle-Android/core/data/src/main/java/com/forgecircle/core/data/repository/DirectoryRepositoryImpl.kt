package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.camelToSnakeCase
import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.data.model.ProfileBookmarkEntity
import com.forgecircle.core.domain.model.Connection
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.DirectoryRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.rpc
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [DirectoryRepository] backed by Supabase.
 *
 * Uses the `profiles` table for directory search, `connections` for
 * networking, and `profile_bookmarks` for saved alumni.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@Singleton
class DirectoryRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : DirectoryRepository {

    override suspend fun searchDirectory(
        query: String,
        filters: Map<String, String>,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Profile> {
        if (auth.currentUserOrNull() == null) return PaginatedResult(emptyList(), 0, false)
        val trimmed = query.trim()
        val likePattern = "%$trimmed%"
        return try {
            val results = postgrest
                .from("profiles")
                .select {
                    filter {
                        if (trimmed.isNotBlank()) {
                            or {
                                ilike("full_name", likePattern)
                                ilike("headline", likePattern)
                                ilike("current_company", likePattern)
                                ilike("current_job_title", likePattern)
                            }
                        }
                        filters.forEach { (key, value) ->
                            if (value.isBlank()) return@forEach
                            val column = key.camelToSnakeCase()
                            when (key.lowercase()) {
                                "graduationyear", "expectedgraduationyear" -> {
                                    value.toIntOrNull()?.let { eq(column, it) }
                                }
                                "department", "location" -> ilike(column, "%$value%")
                                "ismentor", "isavailableformentorship", "isactive", "isverified" -> {
                                    value.toBooleanStrictOrNull()?.let { eq(column, it) }
                                }
                                else -> eq(column, value)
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
            Timber.e(e, "Failed to search directory")
            PaginatedResult(emptyList(), 0, false)
        }
    }

    override suspend fun getConnectionStatus(userId: String): Connection? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            postgrest
                .from("connections")
                .select {
                    filter {
                        or {
                            and {
                                eq("requester_id", currentUserId)
                                eq("recipient_id", userId)
                            }
                            and {
                                eq("requester_id", userId)
                                eq("recipient_id", currentUserId)
                            }
                        }
                    }
                }
                .decodeSingleOrNull<Connection>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load connection status")
            null
        }
    }

    override suspend fun sendConnection(userId: String): Connection? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val body = JsonObject(
                mapOf(
                    "requester_id" to currentUserId.toJsonElement(),
                    "recipient_id" to userId.toJsonElement(),
                    "status" to "pending".toJsonElement(),
                ),
            )
            postgrest
                .from("connections")
                .insert(body) {
                    select()
                }
                .decodeSingleOrNull<Connection>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to send connection")
            null
        }
    }

    override suspend fun acceptConnection(connectionId: String): Connection? {
        return try {
            postgrest
                .from("connections")
                .update(
                    {
                        set("status", "accepted")
                    },
                ) {
                    select()
                    filter {
                        eq("id", connectionId)
                    }
                }
                .decodeSingleOrNull<Connection>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to accept connection")
            null
        }
    }

    override fun getConnections(): Flow<List<Connection>> =
        auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
            } else {
                flow {
                    try {
                        val connections = postgrest
                            .from("connections")
                            .select {
                                filter {
                                    or {
                                        eq("requester_id", userId)
                                        eq("recipient_id", userId)
                                    }
                                }
                            }
                            .decodeList<Connection>()
                        emit(connections)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load connections")
                        emit(emptyList())
                    }
                }
            }
        }

    override suspend fun requestMentorship(
        mentorId: String,
        message: String,
        goals: String,
    ): Result<String> = runCatching {
        postgrest.rpc(
            "mentorship_request_create",
            MentorshipRequestCreateParams(mentorId, message, goals),
        ).decodeAs<String>()
    }.onFailure { Timber.e(it, "Failed to request mentorship") }

    @Serializable
    private data class MentorshipRequestCreateParams(
        val p_mentor_id: String,
        val p_message: String,
        val p_goals: String,
    )

    override fun getBookmarks(): Flow<List<Profile>> =
        auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
            } else {
                flow {
                    try {
                        val bookmarks = postgrest
                            .from("profile_bookmarks")
                            .select {
                                filter {
                                    eq("user_id", userId)
                                }
                            }
                            .decodeList<ProfileBookmarkEntity>()

                        val profileIds = bookmarks.map { it.profileId }.distinct()
                        if (profileIds.isEmpty()) {
                            emit(emptyList())
                            return@flow
                        }

                        val profiles = postgrest
                            .from("profiles")
                            .select {
                                filter {
                                    isIn("id", profileIds)
                                }
                            }
                            .decodeList<Profile>()
                        emit(profiles)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load bookmarks")
                        emit(emptyList())
                    }
                }
            }
        }
}
