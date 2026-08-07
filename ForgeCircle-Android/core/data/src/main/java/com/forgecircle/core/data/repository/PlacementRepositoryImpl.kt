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

    override suspend fun getDrives(
        status: String?,
        offset: Int,
        limit: Int,
    ): PaginatedResult<PlacementDrive> {
        if (auth.currentUserOrNull() == null) return PaginatedResult(emptyList(), 0, false)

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
            PaginatedResult(emptyList(), 0, false)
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
