package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * Placement drive model. Maps to the `placement_drives` table in Supabase.
 *
 * The [status] field can be: `upcoming`, `active`, `completed`, `cancelled`.
 */
@Serializable
data class PlacementDrive(
    val id: String,
    val title: String,
    val companyId: String? = null,
    val companyName: String? = null,
    val description: String? = null,
    val status: String = "upcoming",
    val startDate: String? = null,
    val endDate: String? = null,
    val eligibilityCriteria: String? = null,
    val createdBy: String? = null,
    val createdAt: String? = null,
    val applicantCount: Int = 0,
)

/**
 * Student placement profile. Maps to the `student_placement_profiles` table.
 *
 * Tracks a student's placement status for a specific drive (or general placement).
 */
@Serializable
data class StudentPlacementProfile(
    val id: String,
    val studentId: String,
    val driveId: String? = null,
    val status: String = "pending",
    val resumeUrl: String? = null,
    val cgpa: Double? = null,
    val expectedGraduationYear: Int? = null,
    val department: String? = null,
    val placed: Boolean = false,
    val placedCompany: String? = null,
    val placedPackage: Double? = null,
)
