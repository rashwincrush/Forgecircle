package com.forgecircle.core.auth

import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AuthRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.providers.Google
import io.github.jan.supabase.auth.providers.LinkedIn
import io.github.jan.supabase.auth.providers.builtin.Email
import io.github.jan.supabase.auth.providers.builtin.IDToken
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Implementation of [AuthRepository] backed by [Auth] and [SessionManager].
 *
 * **Note:** OAuth-based providers (Google, LinkedIn) are configured with PKCE
 * deep-link flow. The repository returns the current profile immediately after
 * initiating the OAuth request; the actual session is completed asynchronously
 * via the deep-link callback.
 */
@Singleton
class AuthRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val sessionManager: SessionManager,
) : AuthRepository {

    override suspend fun signIn(email: String, password: String): Profile? =
        try {
            auth.signInWith(Email) {
                this.email = email
                this.password = password
            }
            sessionManager.getCurrentProfile()
        } catch (e: Exception) {
            Timber.e(e, "Failed to sign in")
            null
        }

    override suspend fun signUp(email: String, password: String, fullName: String?): Profile? =
        try {
            val metadata = if (fullName.isNullOrBlank()) {
                emptyMap()
            } else {
                mapOf("full_name" to fullName)
            }
            auth.signUpWith(Email) {
                this.email = email
                this.password = password
                data = JsonObject(metadata.mapValues { JsonPrimitive(it.value) })
            }
            sessionManager.getCurrentProfile()
        } catch (e: Exception) {
            Timber.e(e, "Failed to sign up")
            null
        }

    override suspend fun signInWithGoogle(idToken: String): Profile? =
        try {
            auth.signInWith(IDToken) {
                this.idToken = idToken
                provider = Google
            }
            sessionManager.getCurrentProfile()
        } catch (e: Exception) {
            Timber.e(e, "Failed to sign in with Google ID token")
            null
        }

    override suspend fun signInWithLinkedIn(accessToken: String): Profile? =
        try {
            // LinkedIn uses the PKCE OAuth flow; the accessToken parameter is not
            // consumed directly by supabase-kt. The session will be established
            // asynchronously through the configured deep-link callback.
            auth.signInWith(LinkedIn)
            sessionManager.getCurrentProfile()
        } catch (e: Exception) {
            Timber.e(e, "Failed to initiate LinkedIn sign in")
            null
        }

    override suspend fun signOut() {
        sessionManager.signOut()
    }

    override fun getCurrentUser(): Flow<Profile?> =
        sessionManager.authState.map { state ->
            when (state) {
                is AuthState.Authenticated -> state.profile
                else -> null
            }
        }

    override suspend fun refreshSession(): Profile? =
        try {
            auth.refreshCurrentSession()
            sessionManager.getCurrentProfile()
        } catch (e: Exception) {
            Timber.e(e, "Failed to refresh session")
            null
        }
}
