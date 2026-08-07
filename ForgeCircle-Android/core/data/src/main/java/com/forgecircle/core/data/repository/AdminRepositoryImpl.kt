package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AdminRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlinx.serialization.json.JsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [AdminRepository] backed by Supabase.
 *
 * Uses the `profiles` table for user management and `admin_activity_logs`
 * for activity logs. Intended for admin/super_admin roles only.
 */
@Singleton
class AdminRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : AdminRepository {

    override fun getWorklist(): Flow<List<Profile>> {
        if (auth.currentUserOrNull() == null) {
            return flow { emit(emptyList()) }
        }
        return flow {
            try {
                val results = postgrest
                    .from("profiles")
                    .select {
                        filter {
                            eq("approval_status", "pending")
                        }
                        order("created_at", Order.ASCENDING)
                    }
                    .decodeList<Profile>()
                emit(results)
            } catch (e: Exception) {
                Timber.e(e, "Failed to load admin worklist")
                emit(emptyList())
            }
        }
    }

    override suspend fun getUsers(
        query: String?,
        role: String?,
        approvalStatus: String?,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Profile> {
        if (auth.currentUserOrNull() == null) {
            return PaginatedResult(emptyList(), 0, false)
        }
        val trimmed = query?.trim().orEmpty()
        val likePattern = "%$trimmed%"
        return try {
            val results = postgrest
                .from("profiles")
                .select {
                    filter {
                        if (trimmed.isNotBlank()) {
                            or {
                                ilike("full_name", likePattern)
                                ilike("email", likePattern)
                            }
                        }
                        if (role != null) {
                            eq("role", role)
                        }
                        if (approvalStatus != null) {
                            eq("approval_status", approvalStatus)
                        }
                    }
                    order("created_at", Order.DESCENDING)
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
            Timber.e(e, "Failed to load users for admin")
            PaginatedResult(emptyList(), 0, false)
        }
    }

    override suspend fun getActivityLogs(offset: Int, limit: Int): List<Map<String, String>> {
        if (auth.currentUserOrNull() == null) {
            return emptyList()
        }
        return try {
            val rows = postgrest
                .from("admin_activity_logs")
                .select {
                    order("created_at", Order.DESCENDING)
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<Map<String, String>>()
            rows
        } catch (e: Exception) {
            Timber.e(e, "Failed to load activity logs")
            emptyList()
        }
    }

    override suspend fun approveUser(userId: String): Profile? {
        return try {
            postgrest
                .from("profiles")
                .update({
                    set("approval_status", "approved")
                    set("approved_at", "now()")
                }) {
                    filter {
                        eq("id", userId)
                    }
                    select()
                }
                .decodeSingleOrNull<Profile>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to approve user")
            null
        }
    }

    override suspend fun rejectUser(userId: String): Boolean {
        return try {
            postgrest
                .from("profiles")
                .update({
                    set("approval_status", "rejected")
                }) {
                    filter {
                        eq("id", userId)
                    }
                }
            true
        } catch (e: Exception) {
            Timber.e(e, "Failed to reject user")
            false
        }
    }

    override suspend fun blockUser(userId: String): Profile? {
        return try {
            postgrest
                .from("profiles")
                .update({
                    set("approval_status", "blocked")
                }) {
                    filter {
                        eq("id", userId)
                    }
                    select()
                }
                .decodeSingleOrNull<Profile>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to block user")
            null
        }
    }

}
