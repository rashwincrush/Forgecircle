package com.forgecircle.core.data.model

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/**
 * Internal entity mapping the `group_memberships` table.
 */
@Serializable
internal data class GroupMembershipEntity(
    val id: String? = null,
    @SerialName("group_id")
    val groupId: String,
    @SerialName("user_id")
    val userId: String,
    val role: String = "member",
    val status: String = "pending",
    @SerialName("created_at")
    val createdAt: String? = null,
)
