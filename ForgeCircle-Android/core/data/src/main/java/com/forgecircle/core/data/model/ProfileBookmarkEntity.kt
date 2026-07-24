package com.forgecircle.core.data.model

import kotlinx.serialization.Serializable

/**
 * Internal entity mapping the `profile_bookmarks` table.
 *
 * Columns are converted automatically via the Supabase serializer's
 * snake_case naming strategy (`user_id`, `profile_id`, `created_at`).
 */
@Serializable
internal data class ProfileBookmarkEntity(
    val id: String? = null,
    val userId: String,
    val profileId: String,
    val createdAt: String? = null,
)
