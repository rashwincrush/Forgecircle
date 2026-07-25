package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.PlacementDrive
import com.forgecircle.core.domain.model.StudentPlacementProfile
import com.forgecircle.core.domain.repository.PlacementRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.serialization.json.JsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [PlacementRepository] backed by Supabase.
 *
 * Uses `placement_drives` for drive listings and `student_placement_profiles`
 * for student placement data.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@Singleton
class PlacementRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : PlacementRepository {

    private fun mockPlacementsData(): List<PlacementDrive> = listOf(
        PlacementDrive(
            id = "550e8400-e29b-41d4-a716-446655440000",
            title = "Software Engineer Intern",
            companyId = "6ba7b810-9dad-11d1-80b4-00c04fd430c8",
            companyName = "Google",
            description = "Build features for consumer-facing products in a fast-paced engineering environment.",
            status = "active",
            startDate = "2026-08-01",
            endDate = "2026-09-30",
            eligibilityCriteria = "Open to 2026 and 2027 CS graduates",
            createdBy = "debug-user-id",
            createdAt = "2026-07-20T10:00:00Z",
            applicantCount = 42,
        ),
        PlacementDrive(
            id = "6ba7b810-9dad-11d1-80b4-00c04fd430c8",
            title = "Data Analyst",
            companyId = "6ba7b811-9dad-11d1-80b4-00c04fd430c8",
            companyName = "Microsoft",
            description = "Analyze product metrics and deliver actionable business insights.",
            status = "upcoming",
            startDate = "2026-09-01",
            endDate = "2026-10-15",
            eligibilityCriteria = "Open to 2026 graduates with strong SQL skills",
            createdBy = "debug-user-id",
            createdAt = "2026-07-19T10:00:00Z",
            applicantCount = 18,
        ),
        PlacementDrive(
            id = "6ba7b811-9dad-11d1-80b4-00c04fd430c8",
            title = "Product Manager",
            companyId = "6ba7b812-9dad-11d1-80b4-00c04fd430c8",
            companyName = "Amazon",
            description = "Lead cross-functional teams to launch customer-centric products.",
            status = "active",
            startDate = "2026-08-15",
            endDate = "2026-09-15",
            eligibilityCriteria = "MBA or engineering background preferred",
            createdBy = "debug-user-id",
            createdAt = "2026-07-18T10:00:00Z",
            applicantCount = 27,
        ),
        PlacementDrive(
            id = "6ba7b812-9dad-11d1-80b4-00c04fd430c8",
            title = "UX Designer",
            companyId = "6ba7b813-9dad-11d1-80b4-00c04fd430c8",
            companyName = "Adobe",
            description = "Design intuitive experiences for creative cloud products.",
            status = "completed",
            startDate = "2026-06-01",
            endDate = "2026-06-30",
            eligibilityCriteria = "Portfolio required; open to design graduates",
            createdBy = "debug-user-id",
            createdAt = "2026-07-17T10:00:00Z",
            applicantCount = 35,
        ),
        PlacementDrive(
            id = "6ba7b813-9dad-11d1-80b4-00c04fd430c8",
            title = "Backend Engineer",
            companyId = "6ba7b814-9dad-11d1-80b4-00c04fd430c8",
            companyName = "Flipkart",
            description = "Develop scalable microservices and distributed systems.",
            status = "active",
            startDate = "2026-08-10",
            endDate = "2026-09-20",
            eligibilityCriteria = "Open to 2026 CS and IT graduates",
            createdBy = "debug-user-id",
            createdAt = "2026-07-16T10:00:00Z",
            applicantCount = 56,
        ),
        PlacementDrive(
            id = "6ba7b814-9dad-11d1-80b4-00c04fd430c8",
            title = "Frontend Developer",
            companyId = "6ba7b815-9dad-11d1-80b4-00c04fd430c8",
            companyName = "Stripe",
            description = "Build polished web interfaces and design systems.",
            status = "upcoming",
            startDate = "2026-09-05",
            endDate = "2026-10-05",
            eligibilityCriteria = "Open to 2026 and 2027 graduates",
            createdBy = "debug-user-id",
            createdAt = "2026-07-15T10:00:00Z",
            applicantCount = 12,
        ),
        PlacementDrive(
            id = "6ba7b815-9dad-11d1-80b4-00c04fd430c8",
            title = "Mobile Developer",
            companyId = "6ba7b816-9dad-11d1-80b4-00c04fd430c8",
            companyName = "Uber",
            description = "Create delightful mobile experiences for riders and drivers.",
            status = "active",
            startDate = "2026-08-20",
            endDate = "2026-09-30",
            eligibilityCriteria = "Android or iOS experience preferred",
            createdBy = "debug-user-id",
            createdAt = "2026-07-14T10:00:00Z",
            applicantCount = 33,
        ),
        PlacementDrive(
            id = "6ba7b816-9dad-11d1-80b4-00c04fd430c8",
            title = "DevOps Engineer",
            companyId = "6ba7b817-9dad-11d1-80b4-00c04fd430c8",
            companyName = "Netflix",
            description = "Own CI/CD pipelines and cloud infrastructure for global streaming.",
            status = "upcoming",
            startDate = "2026-09-10",
            endDate = "2026-10-30",
            eligibilityCriteria = "Open to 2026 graduates with cloud exposure",
            createdBy = "debug-user-id",
            createdAt = "2026-07-13T10:00:00Z",
            applicantCount = 9,
        ),
    )

    override suspend fun getDrives(
        status: String?,
        offset: Int,
        limit: Int,
    ): PaginatedResult<PlacementDrive> {
        if (auth.currentUserOrNull() == null) return PaginatedResult(mockPlacementsData(), mockPlacementsData().size, false)

        return try {
            val results = postgrest
                .from("placement_drives")
                .select {
                    filter {
                        eq("is_deleted", false)
                        if (status != null) {
                            eq("status", status)
                        }
                    }
                    order("created_at", Order.DESCENDING)
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<PlacementDrive>()

            PaginatedResult(
                items = results,
                totalCount = results.size,
                hasMore = results.size == limit,
                nextOffset = if (results.size == limit) offset + limit else null,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to load placement drives")
            PaginatedResult(mockPlacementsData(), mockPlacementsData().size, false)
        }
    }

    override fun getDrivesStream(): Flow<List<PlacementDrive>> = flow {
        try {
            val results = postgrest
                .from("placement_drives")
                .select {
                    filter {
                        eq("is_deleted", false)
                    }
                    order("created_at", Order.DESCENDING)
                }
                .decodeList<PlacementDrive>()
            emit(results)
        } catch (e: Exception) {
            Timber.e(e, "Failed to load placement drives stream")
            emit(emptyList())
        }
    }

    override suspend fun getDrive(id: String): PlacementDrive? {
        return try {
            postgrest
                .from("placement_drives")
                .select {
                    filter {
                        eq("id", id)
                    }
                }
                .decodeSingleOrNull<PlacementDrive>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load placement drive")
            null
        }
    }

    override suspend fun applyToDrive(driveId: String, resumeUrl: String?): StudentPlacementProfile? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val body = JsonObject(
                mapOf(
                    "profile_id" to currentUserId.toJsonElement(),
                    "resume_url" to resumeUrl.toJsonElement(),
                    "placement_profile_complete" to true.toJsonElement(),
                ),
            )
            postgrest
                .from("student_placement_profiles")
                .upsert(body) {
                    onConflict = "profile_id"
                    select()
                }
                .decodeSingleOrNull<StudentPlacementProfile>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to apply to placement drive")
            null
        }
    }

    override fun getStudentProfile(): Flow<StudentPlacementProfile?> =
        auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(null) }
            } else {
                flow {
                    try {
                        val result = postgrest
                            .from("student_placement_profiles")
                            .select {
                                filter {
                                    eq("profile_id", userId)
                                }
                            }
                            .decodeSingleOrNull<StudentPlacementProfile>()
                        emit(result)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load student placement profile")
                        emit(null)
                    }
                }
            }
        }

    override suspend fun getDriveApplicants(driveId: String): List<StudentPlacementProfile> {
        return try {
            postgrest
                .from("student_placement_profiles")
                .select {
                    filter {
                        eq("drive_id", driveId)
                    }
                }
                .decodeList<StudentPlacementProfile>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load drive applicants")
            emptyList()
        }
    }
}
