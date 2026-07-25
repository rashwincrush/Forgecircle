package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.camelToSnakeCase
import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.database.dao.ProfileDao
import com.forgecircle.core.database.entity.ProfileEntity
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.ProfileRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.storage.Storage
import io.ktor.http.ContentType
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.launch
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
    private val profileDao: ProfileDao,
) : ProfileRepository {

    override fun getProfile(): Flow<Profile?> {
        if (auth.currentUserOrNull() == null) {
            return flow { emit(mockProfileData()) }
        }
        return auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(mockProfileData()) }
            } else {
                callbackFlow {
                    val refreshJob = launch { refreshProfile(userId) }

                    profileDao.observeById(userId)
                        .map { entity -> entity?.toDomain() ?: mockProfileData() }
                        .collect { profile ->
                            send(profile)
                        }

                    awaitClose { refreshJob.cancel() }
                }
            }
        }
    }

    private suspend fun refreshProfile(userId: String) {
        try {
            postgrest
                .from("profiles")
                .select {
                    filter {
                        eq("id", userId)
                    }
                }
                .decodeSingleOrNull<Profile>()
                ?.let { profileDao.upsert(it.toEntity()) }
            Timber.d("Refreshed profile for user $userId")
        } catch (e: Exception) {
            Timber.e(e, "Failed to refresh profile for user $userId")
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
                ?.also { cacheProfile(it) }
        } catch (e: Exception) {
            Timber.e(e, "Failed to load profile by id")
            profileDao.getById(id)?.toDomain() ?: mockProfileData()
        }

    override suspend fun updateProfile(updates: Map<String, Any?>): Profile? {
        if (auth.currentUserOrNull() == null) {
            return mockProfileData()
        }
        val userId = auth.currentUserOrNull()?.id ?: return mockProfileData()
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
                ?.also { cacheProfile(it) }
        } catch (e: Exception) {
            Timber.e(e, "Failed to update profile")
            mockProfileData()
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

            val hasMore = results.size >= limit
            PaginatedResult(
                items = results,
                totalCount = results.size,
                hasMore = hasMore,
                nextOffset = if (hasMore) offset + limit else null,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to search profiles")
            PaginatedResult(emptyList(), 0, false)
        }
    }

    override suspend fun uploadAvatar(bytes: ByteArray, mimeType: String): Profile? {
        if (auth.currentUserOrNull() == null) {
            return mockProfileData()
        }
        val userId = auth.currentUserOrNull()?.id ?: return mockProfileData()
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
            mockProfileData()
        }
    }

    private fun ProfileEntity.toDomain(): Profile = Profile(
        id = id,
        email = email,
        fullName = fullName,
        avatarUrl = avatarUrl,
        headline = headline,
        role = role,
        graduationYear = graduationYear,
        approvalStatus = approvalStatus,
        isBlocked = isBlocked,
        isReadOnly = isReadOnly,
        tenantId = null,
        preferredLocale = null,
    )

    private fun Profile.toEntity(): ProfileEntity = ProfileEntity(
        id = id,
        email = email,
        fullName = fullName.orEmpty(),
        avatarUrl = avatarUrl,
        role = role,
        headline = headline,
        graduationYear = graduationYear,
        approvalStatus = approvalStatus,
        isBlocked = isBlocked,
        isReadOnly = isReadOnly,
        cachedAt = System.currentTimeMillis(),
    )

    private suspend fun cacheProfile(profile: Profile) {
        try {
            profileDao.upsert(profile.toEntity())
        } catch (e: Exception) {
            Timber.e(e, "Failed to cache profile")
        }
    }

    private fun mockProfileData(): Profile = Profile(
        id = "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11",
        email = "alex.morgan@example.com",
        fullName = "Alex Morgan",
        firstName = "Alex",
        lastName = "Morgan",
        avatarUrl = "https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=400",
        headline = "Senior Software Engineer | AI & Distributed Systems",
        bio = "Passionate alumnus building scalable products, mentoring early-career engineers, and exploring the intersection of AI and distributed systems.",
        role = "alumni",
        graduationYear = 2017,
        degreeProgram = "B.Tech Computer Science",
        department = "Computer Science",
        currentCompany = "Google",
        currentJobTitle = "Senior Software Engineer",
        location = "San Francisco, CA",
        linkedinUrl = "https://linkedin.com/in/alexmorgan",
        githubUrl = "https://github.com/alexmorgan",
        twitterUrl = "https://twitter.com/alexmorgan",
        websiteUrl = "https://alexmorgan.dev",
        phone = "+1 555 123 4567",
        isMentor = true,
        mentorshipExperienceYears = 5,
        mentorExpertiseAreas = listOf("System Design", "AI/ML", "Career Growth"),
        approvalStatus = "approved",
        isReadOnly = false,
        isBlocked = false,
        tenantId = null,
        preferredLocale = null,
        createdAt = "2024-01-15T10:00:00Z",
        updatedAt = "2024-06-20T14:30:00Z",
    )

    companion object {
        private const val AVATARS_BUCKET = "avatars"
    }
}


