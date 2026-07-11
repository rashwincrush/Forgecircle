package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * Connection (network) model. Maps to the `connections` table in Supabase.
 *
 * The [status] field can be: `pending`, `accepted`, `connected`, `blocked`.
 *
 * The [requester] and [recipient] fields are populated via Supabase joins.
 */
@Serializable
data class Connection(
    val id: String,
    val requesterId: String,
    val recipientId: String,
    val status: String = "pending",
    val createdAt: String? = null,
    val requester: Profile? = null,
    val recipient: Profile? = null,
)
