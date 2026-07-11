package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import kotlinx.coroutines.flow.Flow

/**
 * Repository for user profile operations.
 */
interface ProfileRepository {

    /** Get the current user's profile as a reactive stream. */
    fun getProfile(): Flow<Profile?>

    /** Fetch a single profile by ID. */
    suspend fun getProfileById(id: String): Profile?

    /**
     * Update the current user's profile with the given fields.
     * @return The updated [Profile], or `null` on failure.
     */
    suspend fun updateProfile(updates: Map<String, Any?>): Profile?

    /**
     * Search public profiles by query string.
     * @param query Search term (name, headline, company, etc.)
     * @param offset Pagination offset.
     * @param limit Maximum number of results.
     */
    suspend fun searchProfiles(query: String, offset: Int = 0, limit: Int = 20): PaginatedResult<Profile>

    /**
     * Upload an avatar image and update the profile's [Profile.avatarUrl].
     * @param bytes Raw image bytes.
     * @param mimeType MIME type of the image (e.g. `image/jpeg`).
     * @return The updated [Profile] with the new avatar URL, or `null` on failure.
     */
    suspend fun uploadAvatar(bytes: ByteArray, mimeType: String): Profile?
}
