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

    private fun mockGroupsData(): List<Group> = listOf(
        Group(
            id = "7f8c9d0a-1b2c-3d4e-5f6a-7b8c9d0e1f2a",
            name = "Computer Science Alumni",
            description = "A community for CS graduates to share career updates, referrals, and mentorship opportunities.",
            groupAvatarUrl = null,
            isPrivate = false,
            isArchived = false,
            isAdminOnlyPosts = false,
            isApproved = true,
            approvalStatus = "approved",
            tags = listOf("Technology", "Alumni", "Mentorship"),
            createdBy = "a0b1c2d3-e4f5-6789-90ab-cdef12345678",
            createdAt = "2024-01-15T10:30:00Z",
            memberCount = 124,
            memberRole = null,
        ),
        Group(
            id = "a1b2c3d4-e5f6-7a8b-9c0d-1e2f3a4b5c6d",
            name = "Product Management Circle",
            description = "For PMs and aspiring product leaders to discuss strategy, roadmaps, and product launches.",
            groupAvatarUrl = null,
            isPrivate = false,
            isArchived = false,
            isAdminOnlyPosts = false,
            isApproved = true,
            approvalStatus = "approved",
            tags = listOf("Product", "Career", "Leadership"),
            createdBy = "b1c2d3e4-f5a6-7890-01bc-def234567890",
            createdAt = "2024-02-10T14:00:00Z",
            memberCount = 87,
            memberRole = null,
        ),
        Group(
            id = "b2c3d4e5-f6a7-8b9c-0d1e-2f3a4b5c6d7e",
            name = "Design & UX Guild",
            description = "UX and UI designers sharing portfolios, feedback, and the latest industry trends.",
            groupAvatarUrl = null,
            isPrivate = false,
            isArchived = false,
            isAdminOnlyPosts = false,
            isApproved = true,
            approvalStatus = "approved",
            tags = listOf("Design", "UX", "Creative"),
            createdBy = "c2d3e4f5-a6b7-8901-bcde-f23456789012",
            createdAt = "2024-03-05T09:15:00Z",
            memberCount = 56,
            memberRole = null,
        ),
        Group(
            id = "c3d4e5f6-a7b8-9c0d-1e2f-3a4b5c6d7e8f",
            name = "Finance & Investment Club",
            description = "Alumni in banking, investing, and fintech exchanging insights and opportunities.",
            groupAvatarUrl = null,
            isPrivate = false,
            isArchived = false,
            isAdminOnlyPosts = false,
            isApproved = true,
            approvalStatus = "approved",
            tags = listOf("Finance", "Fintech", "Investing"),
            createdBy = "d3e4f5a6-b7c8-9012-cdef-234567890123",
            createdAt = "2024-03-22T11:45:00Z",
            memberCount = 73,
            memberRole = null,
        ),
        Group(
            id = "d4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a",
            name = "Entrepreneurs & Founders",
            description = "A network of alumni building startups, side projects, and new ventures.",
            groupAvatarUrl = null,
            isPrivate = false,
            isArchived = false,
            isAdminOnlyPosts = false,
            isApproved = true,
            approvalStatus = "approved",
            tags = listOf("Startups", "Entrepreneurship", "Networking"),
            createdBy = "e4f5a6b7-c8d9-0123-defa-234567890123",
            createdAt = "2024-04-08T16:20:00Z",
            memberCount = 92,
            memberRole = null,
        ),
        Group(
            id = "e5f6a7b8-c9d0-1e2f-3a4b-5c6d7e8f9a0b",
            name = "Data Science & AI",
            description = "Machine learning practitioners, data analysts, and AI researchers collaborating.",
            groupAvatarUrl = null,
            isPrivate = false,
            isArchived = false,
            isAdminOnlyPosts = false,
            isApproved = true,
            approvalStatus = "approved",
            tags = listOf("Data Science", "AI", "Machine Learning"),
            createdBy = "f5a6b7c8-d9e0-1234-efab-234567890123",
            createdAt = "2024-05-12T08:50:00Z",
            memberCount = 68,
            memberRole = null,
        ),
        Group(
            id = "f6a7b8c9-d0e1-2f3a-4b5c-6d7e8f9a0b1c",
            name = "Marketing & Growth",
            description = "Digital marketers, growth hackers, and brand strategists sharing playbooks.",
            groupAvatarUrl = null,
            isPrivate = false,
            isArchived = false,
            isAdminOnlyPosts = false,
            isApproved = true,
            approvalStatus = "approved",
            tags = listOf("Marketing", "Growth", "Branding"),
            createdBy = "a6b7c8d9-e0f1-2345-fabc-234567890123",
            createdAt = "2024-06-01T13:10:00Z",
            memberCount = 45,
            memberRole = null,
        ),
        Group(
            id = "a7b8c9d0-e1f2-3a4b-5c6d-7e8f9a0b1c2d",
            name = "General Alumni Lounge",
            description = "An open space for all alumni to connect, share updates, and support each other.",
            groupAvatarUrl = null,
            isPrivate = false,
            isArchived = false,
            isAdminOnlyPosts = false,
            isApproved = true,
            approvalStatus = "approved",
            tags = listOf("General", "Networking", "Community"),
            createdBy = "b7c8d9e0-f1a2-3456-abcd-234567890123",
            createdAt = "2024-06-20T17:00:00Z",
            memberCount = 210,
            memberRole = null,
        ),
    )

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
            PaginatedResult(mockGroupsData(), mockGroupsData().size, false)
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
