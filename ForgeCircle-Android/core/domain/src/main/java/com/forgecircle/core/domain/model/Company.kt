package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * Company model. Maps to the `companies` table in Supabase.
 */
@Serializable
data class Company(
    val id: String,
    val name: String,
    val description: String? = null,
    val logoUrl: String? = null,
    val website: String? = null,
    val industry: String? = null,
    val size: String? = null,
    val location: String? = null,
    val linkedinUrl: String? = null,
    val createdBy: String? = null,
    val createdAt: String? = null,
)
