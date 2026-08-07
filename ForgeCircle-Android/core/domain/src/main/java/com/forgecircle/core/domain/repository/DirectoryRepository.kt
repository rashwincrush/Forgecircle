package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.Connection
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import kotlinx.coroutines.flow.Flow

/**
 * Repository for the alumni directory and connection (networking) operations.
 */
interface DirectoryRepository {

    /**
     * Search the alumni directory.
     * @param query Search term.
     * @param filters Optional map of filter keys to values (e.g. `department`,
     *   `graduationYear`, `location`).
     * @param offset Pagination offset.
     * @param limit Maximum number of results.
     */
    suspend fun searchDirectory(
        query: String,
        filters: Map<String, String> = emptyMap(),
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<Profile>

    /**
     * Get the connection status between the current user and [userId].
     * @return The [Connection] if one exists, or `null` otherwise.
     */
    suspend fun getConnectionStatus(userId: String): Connection?

    /**
     * Send a connection request to [userId].
     * @return The created [Connection], or `null` on failure.
     */
    suspend fun sendConnection(userId: String): Connection?

    /**
     * Accept a pending connection request from [connectionId].
     * @return The updated [Connection], or `null` on failure.
     */
    suspend fun acceptConnection(connectionId: String): Connection?

    /**
     * Get all connection records involving the current user (accepted, pending,
     * blocked, etc.) as a reactive stream. Used to render connection state in
     * the directory.
     */
    fun getConnections(): Flow<List<Connection>>

    /**
     * Get the current user's bookmarked profiles as a reactive stream.
     */
    fun getBookmarks(): Flow<List<Profile>>

    /**
     * Send a mentorship request to [mentorId].
     * @return A [Result] indicating success or an error message.
     */
    suspend fun requestMentorship(
        mentorId: String,
        message: String,
        goals: String,
    ): Result<String>
}
