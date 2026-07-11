package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import kotlinx.coroutines.flow.Flow

/**
 * Repository for admin operations: user approval, blocking, worklist, and
 * activity logs.
 */
interface AdminRepository {

    /**
     * Get the admin worklist (users pending approval) as a reactive stream.
     */
    fun getWorklist(): Flow<List<Profile>>

    /**
     * Get a paginated list of all users.
     * @param query Optional search term.
     * @param role Optional role filter.
     * @param approvalStatus Optional approval status filter.
     * @param offset Pagination offset.
     * @param limit Maximum number of results.
     */
    suspend fun getUsers(
        query: String? = null,
        role: String? = null,
        approvalStatus: String? = null,
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<Profile>

    /**
     * Get platform activity logs.
     * @param offset Pagination offset.
     * @param limit Maximum number of entries.
     */
    suspend fun getActivityLogs(offset: Int = 0, limit: Int = 50): List<Map<String, String>>

    /**
     * Approve a pending user.
     * @return The updated [Profile], or `null` on failure.
     */
    suspend fun approveUser(userId: String): Profile?

    /**
     * Reject a pending user.
     * @return `true` on success.
     */
    suspend fun rejectUser(userId: String): Boolean

    /**
     * Block a user.
     * @return The updated [Profile], or `null` on failure.
     */
    suspend fun blockUser(userId: String): Profile?
}
