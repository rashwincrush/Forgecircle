package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.PlacementDrive
import com.forgecircle.core.domain.model.StudentPlacementProfile
import kotlinx.coroutines.flow.Flow

/**
 * Repository for placement drives and student placement profiles.
 */
interface PlacementRepository {

    /**
     * Get a paginated list of placement drives.
     * @param status Optional status filter (`upcoming`, `active`, `completed`,
     *   `cancelled`).
     * @param offset Pagination offset.
     * @param limit Maximum number of results.
     */
    suspend fun getDrives(
        status: String? = null,
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<PlacementDrive>

    /** Get a reactive stream of placement drives. */
    fun getDrivesStream(): Flow<List<PlacementDrive>>

    /** Fetch a single placement drive by ID. */
    suspend fun getDrive(id: String): PlacementDrive?

    /**
     * Apply to a placement drive.
     * @return The created [StudentPlacementProfile], or `null` on failure.
     */
    suspend fun applyToDrive(driveId: String, resumeUrl: String? = null): StudentPlacementProfile?

    /**
     * Get the current student's placement profile as a reactive stream.
     */
    fun getStudentProfile(): Flow<StudentPlacementProfile?>

    /**
     * Get all applicant profiles for a drive (placement officer/admin only).
     */
    suspend fun getDriveApplicants(driveId: String): List<StudentPlacementProfile>
}
