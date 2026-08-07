package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.database.dao.GroupDao
import com.forgecircle.core.database.entity.GroupEntity
import com.forgecircle.core.data.model.GroupMembershipEntity
import com.forgecircle.core.domain.model.Group
import com.forgecircle.core.domain.model.GroupPost
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.GroupRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.encodeToJsonElement
import kotlinx.serialization.json.jsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [GroupRepository] backed by Supabase.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@Singleton
class GroupRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
    private val groupDao: GroupDao,
) : GroupRepository {

    private val json = Json { ignoreUnknownKeys = true }

    private fun GroupEntity.toDomain(): Group = Group(
        id = id,
        name = name,
        description = description,
        groupAvatarUrl = null,
        isPrivate = isPrivate,
        isArchived = false,
        isAdminOnlyPosts = false,
        isApproved = true,
        approvalStatus = "approved",
        tags = emptyList(),
        createdBy = null,
        createdAt = null,
        memberCount = memberCount,
        memberRole = null,
    )

    private fun Group.toEntity(): GroupEntity = GroupEntity(
        id = id,
        name = name,
        description = description,
        isPrivate = isPrivate,
        memberCount = memberCount,
        cachedAt = System.currentTimeMillis(),
    )

    override suspend fun getGroups(
        query: String?,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Group> {
        if (auth.currentUserOrNull() == null) return fallbackGroups()
        val trimmed = query?.trim().orEmpty()
        val likePattern = "%$trimmed%"
        return try {
            val results = postgrest
                .from("groups")
                .select {
                    filter {
                        eq("is_approved", true)
                        eq("is_archived", false)
                        eq("visibility", "public")
                        if (trimmed.isNotBlank()) {
                            or {
                                ilike("name", likePattern)
                                ilike("description", likePattern)
                            }
                        }
                    }
                    order("created_at", Order.DESCENDING)
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<Group>()

            cacheGroups(results)
            PaginatedResult(
                items = results,
                totalCount = results.size,
                hasMore = results.size == limit,
                nextOffset = if (results.size == limit) offset + limit else null,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to load groups")
            fallbackGroups()
        }
    }

    private suspend fun fallbackGroups(): PaginatedResult<Group> {
        val cached = groupDao.getAll().map { it.toDomain() }
        return if (cached.isNotEmpty()) {
            PaginatedResult(cached, cached.size, false)
        } else {
            PaginatedResult(emptyList(), 0, false)
        }
    }

    private suspend fun cacheGroups(groups: List<Group>) {
        try {
            groupDao.upsertAll(groups.map { it.toEntity() })
        } catch (e: Exception) {
            Timber.e(e, "Failed to cache groups")
        }
    }

    override fun getGroupsStream(): Flow<List<Group>> = flow {
        try {
            val results = postgrest
                .from("groups")
                .select {
                    filter {
                        eq("is_approved", true)
                        eq("is_archived", false)
                        eq("visibility", "public")
                    }
                    order("created_at", Order.DESCENDING)
                }
                .decodeList<Group>()
            emit(results)
        } catch (e: Exception) {
            Timber.e(e, "Failed to load groups stream")
            emit(emptyList())
        }
    }

    override suspend fun getGroup(id: String): Group? {
        return try {
            postgrest
                .from("groups")
                .select {
                    filter {
                        eq("id", id)
                    }
                }
                .decodeSingleOrNull<Group>()
                ?.also { cacheGroups(listOf(it)) }
        } catch (e: Exception) {
            Timber.e(e, "Failed to load group")
            groupDao.getById(id)?.toDomain()
        }
    }

    override suspend fun createGroup(group: Group): Group? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val base = json
                .encodeToJsonElement(group)
                .jsonObject
                .filterKeys { it != "id" && it != "created_at" && it != "updated_at" }
                .toMutableMap()
            base["created_by"] = currentUserId.toJsonElement()
            base["is_archived"] = false.toJsonElement()
            base["approval_status"] = "approved".toJsonElement()
            base["visibility"] = "public".toJsonElement()

            postgrest
                .from("groups")
                .insert(JsonObject(base)) {
                    select()
                }
                .decodeSingleOrNull<Group>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to create group")
            null
        }
    }

    override suspend fun joinGroup(groupId: String): Boolean {
        val currentUserId = auth.currentUserOrNull()?.id ?: return false
        return try {
            val visibility = getGroup(groupId)?.let { group ->
                if (group.isPrivate) "private" else "public"
            } ?: "public"
            val membershipStatus = if (visibility == "public") "approved" else "pending"

            val body = JsonObject(
                mapOf(
                    "group_id" to groupId.toJsonElement(),
                    "user_id" to currentUserId.toJsonElement(),
                    "role" to "member".toJsonElement(),
                    "status" to membershipStatus.toJsonElement(),
                ),
            )
            postgrest
                .from("group_memberships")
                .upsert(body) {
                    onConflict = "group_id, user_id"
                    select()
                }
            true
        } catch (e: Exception) {
            Timber.e(e, "Failed to join group")
            false
        }
    }

    override fun getGroupPosts(groupId: String): Flow<List<GroupPost>> = flow {
        try {
            val results = postgrest
                .from("group_posts")
                .select {
                    filter {
                        eq("group_id", groupId)
                        eq("status", "published")
                    }
                    order("created_at", Order.DESCENDING)
                }
                .decodeList<GroupPost>()
            emit(results)
        } catch (e: Exception) {
            Timber.e(e, "Failed to load group posts")
            emit(emptyList())
        }
    }

    override suspend fun createPost(
        groupId: String,
        content: String,
        imageUrl: String?,
        parentPostId: String?,
    ): GroupPost? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val body = JsonObject(
                mapOf(
                    "group_id" to groupId.toJsonElement(),
                    "user_id" to currentUserId.toJsonElement(),
                    "content" to content.toJsonElement(),
                    "image_url" to imageUrl.toJsonElement(),
                    "parent_post_id" to parentPostId.toJsonElement(),
                    "status" to "published".toJsonElement(),
                    "has_image" to (imageUrl != null).toJsonElement(),
                ),
            )
            postgrest
                .from("group_posts")
                .insert(body) {
                    select()
                }
                .decodeSingleOrNull<GroupPost>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to create group post")
            null
        }
    }

    override suspend fun getGroupMembers(groupId: String): List<Profile> {
        return try {
            val memberships = postgrest
                .from("group_memberships")
                .select {
                    filter {
                        eq("group_id", groupId)
                        eq("status", "approved")
                    }
                }
                .decodeList<GroupMembershipEntity>()

            val userIds = memberships.map { it.userId }.distinct()
            if (userIds.isEmpty()) return emptyList()

            postgrest
                .from("profiles")
                .select {
                    filter {
                        isIn("id", userIds)
                    }
                }
                .decodeList<Profile>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load group members")
            emptyList()
        }
    }
}
