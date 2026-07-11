package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.Group
import com.forgecircle.core.domain.model.GroupPost
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import kotlinx.coroutines.flow.Flow

/**
 * Repository for groups, posts, and membership.
 */
interface GroupRepository {

    /**
     * Get a paginated list of approved groups.
     * @param query Optional search term.
     * @param offset Pagination offset.
     * @param limit Maximum number of results.
     */
    suspend fun getGroups(
        query: String? = null,
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<Group>

    /** Get a reactive stream of groups. */
    fun getGroupsStream(): Flow<List<Group>>

    /** Fetch a single group by ID. */
    suspend fun getGroup(id: String): Group?

    /**
     * Create a new group.
     * @return The created [Group], or `null` on failure.
     */
    suspend fun createGroup(group: Group): Group?

    /**
     * Join a group (or send a join request for private groups).
     * @return `true` on success.
     */
    suspend fun joinGroup(groupId: String): Boolean

    /**
     * Get posts for a group as a reactive stream.
     */
    fun getGroupPosts(groupId: String): Flow<List<GroupPost>>

    /**
     * Create a post in a group.
     * @return The created [GroupPost], or `null` on failure.
     */
    suspend fun createPost(
        groupId: String,
        content: String,
        imageUrl: String? = null,
        parentPostId: String? = null,
    ): GroupPost?

    /**
     * Get the members of a group.
     */
    suspend fun getGroupMembers(groupId: String): List<Profile>
}
