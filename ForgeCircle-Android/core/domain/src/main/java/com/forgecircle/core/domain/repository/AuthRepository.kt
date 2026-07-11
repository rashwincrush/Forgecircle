package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.Profile
import kotlinx.coroutines.flow.Flow

/**
 * Repository for authentication operations.
 *
 * Implementations are provided by the `:core:auth` or `:core:data` modules
 * (backed by Supabase Auth).
 */
interface AuthRepository {

    /**
     * Sign in with email and password.
     * @return The signed-in user's [Profile], or `null` if sign-in failed.
     */
    suspend fun signIn(email: String, password: String): Profile?

    /**
     * Sign up with email, password, and optional full name.
     * @return The newly created user's [Profile], or `null` if sign-up failed.
     */
    suspend fun signUp(email: String, password: String, fullName: String? = null): Profile?

    /**
     * Sign in with Google OAuth.
     * @return The signed-in user's [Profile], or `null` if sign-in failed.
     */
    suspend fun signInWithGoogle(idToken: String): Profile?

    /**
     * Sign in with LinkedIn OAuth.
     * @return The signed-in user's [Profile], or `null` if sign-in failed.
     */
    suspend fun signInWithLinkedIn(accessToken: String): Profile?

    /**
     * Sign out the current user.
     */
    suspend fun signOut()

    /**
     * Get the currently authenticated user's profile as a reactive stream.
     * Emits `null` when no user is signed in.
     */
    fun getCurrentUser(): Flow<Profile?>

    /**
     * Refresh the current session and return the updated profile, or `null`
     * if the session could not be refreshed.
     */
    suspend fun refreshSession(): Profile?
}
