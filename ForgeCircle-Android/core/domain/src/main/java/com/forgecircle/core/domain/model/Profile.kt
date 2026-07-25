package com.forgecircle.core.domain.model

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/**
 * Core user profile model. Maps to the `profiles` table in Supabase.
 *
 * The [role] field determines access level:
 * - `alumni` — graduated user
 * - `student` — current student
 * - `employer` — company recruiter
 * - `admin` — platform administrator
 * - `super_admin` — full access
 * - `placement_officer` — placement cell staff
 */
@Serializable
data class Profile(
    val id: String,
    val email: String,
    val fullName: String? = null,
    val firstName: String? = null,
    val lastName: String? = null,
    val avatarUrl: String? = null,
    val headline: String? = null,
    val bio: String? = null,
    val role: String = "alumni",
    val graduationYear: Int? = null,
    val expectedGraduationYear: Int? = null,
    val degreeProgram: String? = null,
    val department: String? = null,
    val currentCompany: String? = null,
    val currentJobTitle: String? = null,
    val location: String? = null,
    val linkedinUrl: String? = null,
    val githubUrl: String? = null,
    val twitterUrl: String? = null,
    val websiteUrl: String? = null,
    val phone: String? = null,
    val isAdmin: Boolean = false,
    val isMentor: Boolean = false,
    val mentorshipExperienceYears: Int? = null,
    @SerialName("mentor_topics")
    val mentorExpertiseAreas: List<String> = emptyList(),
    val approvalStatus: String = "approved",
    val isReadOnly: Boolean = false,
    val isBlocked: Boolean = false,
    @SerialName("tenant_id")
    val tenantId: String? = null,
    @SerialName("preferred_locale")
    val preferredLocale: String? = null,
    val createdAt: String? = null,
    val updatedAt: String? = null,
)
