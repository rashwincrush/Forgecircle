package com.forgecircle.core.domain.model

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/**
 * Job posting model. Maps to the `jobs` table in Supabase.
 *
 * The [jobType] field can be: `full-time`, `part-time`, `internship`, `contract`.
 */
@Serializable
data class Job(
    val id: String,
    val title: String,
    val description: String? = null,
    val requirements: String? = null,
    @SerialName("company_name")
    val company: String? = null,
    val companyId: String? = null,
    val location: String? = null,
    val jobType: String? = null,
    val salaryMin: Int? = null,
    val salaryMax: Int? = null,
    val salaryCurrency: String = "INR",
    val experienceLevel: String? = null,
    @SerialName("skills")
    val skillsRequired: List<String> = emptyList(),
    val postedBy: String? = null,
    val isActive: Boolean = true,
    @SerialName("deadline")
    val applicationDeadline: String? = null,
    val createdAt: String? = null,
    val updatedAt: String? = null,
)
