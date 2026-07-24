package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.camelToSnakeCase
import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.ProfileRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.storage.Storage
import io.ktor.http.ContentType
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [ProfileRepository] backed by Supabase.
 *
 * - Reads use `Postgrest` and snake_case JSON keys are mapped to camelCase
 *   Kotlin properties by the global serializer configured in `SupabaseClientProvider`.
 * - Mutations are scoped to the currently authenticated user. Update keys are
 *   converted from camelCase to snake_case and values are encoded as JsonElements
 *   so PostgREST receives the correct Postgres column names and types.
 * - Avatar uploads are stored in the `avatars` bucket and the returned public URL
 *   is persisted on the profile.
 */
@Singleton
class ProfileRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
    private val storage: Storage,
) : ProfileRepository {

    override fun getProfile(): Flow<Profile?> = auth.sessionStatus.flatMapLatest { status ->
        flow {
            if (status is SessionStatus.Authenticated) {
                val userId = auth.currentUserOrNull()?.id
                emit(userId?.let { getProfileById(it) })
            } else {
                emit(null)
            }
        }
    }

    override suspend fun getProfileById(id: String): Profile? =
        try {
            postgrest
                .from("profiles")
                .select {
                    filter {
                        eq("id", id)
                    }
                }
                .decodeSingleOrNull<Profile>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load profile by id")
            null
        }

    override suspend fun updateProfile(updates: Map<String, Any?>): Profile? {
        val userId = auth.currentUserOrNull()?.id ?: return null
        return try {
            postgrest
                .from("profiles")
                .update(
                    {
                        updates.forEach { (key, value) ->
                            set(key.camelToSnakeCase(), value.toJsonElement())
                        }
                    },
                ) {
                    select()
                    filter {
                        eq("id", userId)
                    }
                }
                .decodeSingleOrNull<Profile>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to update profile")
            null
        }
    }

    override suspend fun searchProfiles(
        query: String,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Profile> {
        val likePattern = "%${query.trim()}%"
        return try {
            val results = postgrest
                .from("profiles")
                .select {
                    filter {
                        or {
                            ilike("full_name", likePattern)
                            ilike("headline", likePattern)
                            ilike("current_company", likePattern)
                            ilike("current_job_title", likePattern)
                        }
                    }
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<Profile>()

            PaginatedResult(
                items = results,
                offset = offset,
                limit = limit,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to search profiles")
            PaginatedResult(emptyList(), offset, limit)
        }
    }

    override suspend fun uploadAvatar(bytes: ByteArray, mimeType: String): Profile? {
        val userId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val extension = when (mimeType) {
                "image/png" -> "png"
                "image/webp" -> "webp"
                else -> "jpg"
            }
            val path = "$userId/avatar.$extension"
            val bucket = storage.from(AVATARS_BUCKET)
            bucket.upload(path, bytes) {
                upsert = true
                contentType = ContentType.parse(mimeType)
            }

            val publicUrl = bucket.publicUrl(path)
            updateProfile(mapOf("avatar_url" to publicUrl))
        } catch (e: Exception) {
            Timber.e(e, "Failed to upload avatar")
            null
        }
    }

    companion object {
        private const val AVATARS_BUCKET = "avatars"
    }
}


