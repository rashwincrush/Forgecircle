package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * Group model. Maps to the `groups` table in Supabase.
 *
 * The [memberRole] field (populated for the current user) can be:
 * `admin`, `moderator`, `member`, `pending`.
 */
@Serializable
data class Group(
    val id: String,
    val name: String,
    val description: String? = null,
    val groupAvatarUrl: String? = null,
    val isPrivate: Boolean = false,
    val isArchived: Boolean = false,
    val isAdminOnlyPosts: Boolean = false,
    val isApproved: Boolean = true,
    val approvalStatus: String = "approved",
    val tags: List<String> = emptyList(),
    val createdBy: String? = null,
    val createdAt: String? = null,
    val memberCount: Int = 0,
    val memberRole: String? = null,
)
