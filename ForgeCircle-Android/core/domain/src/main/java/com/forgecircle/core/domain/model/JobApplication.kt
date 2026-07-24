package com.forgecircle.core.domain.model

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/**
 * Job application model. Maps to the `job_applications` table in Supabase.
 *
 * The [status] field can be:
 * `pending`, `reviewed`, `shortlisted`, `interviewed`, `offered`, `rejected`.
 *
 * The [job] and [applicant] fields are populated via Supabase joins.
 */
@Serializable
data class JobApplication(
    val id: String,
    val jobId: String,
    val applicantId: String,
    val status: String = "pending",
    val coverLetter: String? = null,
    val resumeUrl: String? = null,
    @SerialName("submitted_at")
    val applicationDate: String? = null,
    val createdAt: String? = null,
    val updatedAt: String? = null,
    // Joined fields
    val job: Job? = null,
    val applicant: Profile? = null,
)
