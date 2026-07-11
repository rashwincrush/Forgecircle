package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * Giving campaign model. Maps to the `giving_campaigns` table in Supabase.
 */
@Serializable
data class GivingCampaign(
    val id: String,
    val title: String,
    val description: String? = null,
    val targetAmount: Double = 0.0,
    val raisedAmount: Double = 0.0,
    val currency: String = "INR",
    val imageUrl: String? = null,
    val isActive: Boolean = true,
    val startDate: String? = null,
    val endDate: String? = null,
    val createdAt: String? = null,
)

/**
 * Giving contribution model. Maps to the `giving_contributions` table.
 *
 * The [campaign] field is populated via a Supabase join when a campaign is associated.
 */
@Serializable
data class GivingContribution(
    val id: String,
    val campaignId: String? = null,
    val userId: String,
    val amount: Double,
    val currency: String = "INR",
    val isRecurring: Boolean = false,
    val recurringFrequency: String? = null,
    val status: String = "completed",
    val createdAt: String? = null,
    val campaign: GivingCampaign? = null,
)
