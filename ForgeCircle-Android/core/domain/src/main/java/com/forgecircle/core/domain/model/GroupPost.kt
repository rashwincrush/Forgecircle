package com.forgecircle.core.domain.model

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/**
 * Group post model. Maps to the `group_posts` table in Supabase.
 *
 * When [parentPostId] is non-null the post is a comment on the parent post.
 */
@Serializable
data class GroupPost(
    val id: String,
    val groupId: String,
    val content: String,
    val imageUrl: String? = null,
    @SerialName("user_id")
    val authorId: String? = null,
    val authorName: String? = null,
    val authorAvatarUrl: String? = null,
    val parentPostId: String? = null,
    val createdAt: String? = null,
    val commentCount: Int = 0,
)
