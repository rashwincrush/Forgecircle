package com.forgecircle.core.auth

import com.forgecircle.core.common.util.camelToSnakeCase
import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.network.NetworkError
import com.forgecircle.core.network.NetworkResult
import com.forgecircle.core.network.safeApiCall
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.auth.providers.Google
import io.github.jan.supabase.auth.providers.LinkedIn
import io.github.jan.supabase.auth.providers.builtin.Email
import io.github.jan.supabase.postgrest.Postgrest
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.onStart
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Manages the authentication session using Supabase Auth and Postgrest.
 *
 * Exposes a single [authState] [Flow] that the UI layer (via [AuthViewModel])
 * observes to react to sign-in, sign-out, onboarding, approval, and rejection
 * transitions.
 *
 * The flow is derived from Supabase's [SessionStatus] and enriched with
 * profile data fetched from the `profiles` table.
 */
@Singleton
class SessionManager @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
    private val featureFlagManager: FeatureFlagManager,
) {

    /**
     * The current authentication state, observable by the UI.
     *
     * Derived from [auth.sessionStatus] via [flatMapLatest]: each session
     * status change triggers a profile fetch (when authenticated) and
     * emits the resulting [AuthState].
     */
    @OptIn(ExperimentalCoroutinesApi::class)
    val authState: Flow<AuthState> = auth.sessionStatus
        .onStart { emit(SessionStatus.Initializing) }
        .flatMapLatest { status -> resolveAuthState(status) }

    // ── Public auth actions ────────────────────────────────────────────────

    /**
     * Signs in a user with email and password.
     */
    suspend fun signInWithEmail(email: String, password: String): NetworkResult<Unit> =
        safeApiCall {
            auth.signInWith(Email) {
                this.email = email
                this.password = password
            }
        }

    /**
     * Signs up a new user with email, password, and optional metadata
     * (e.g. role, full_name) stored in the user's `user_metadata`.
     */
    suspend fun signUpWithEmail(
        email: String,
        password: String,
        metadata: Map<String, String>,
    ): NetworkResult<Unit> = safeApiCall {
        auth.signUpWith(Email) {
            this.email = email
            this.password = password
            this.data = metadata.toJsonObject()
        }
    }

    /**
     * Initiates Google OAuth sign-in via deep-link callback.
     * The result is delivered asynchronously through [authState].
     */
    suspend fun signInWithGoogle(): NetworkResult<Unit> = safeApiCall {
        auth.signInWith(Google)
    }

    /**
     * Initiates LinkedIn OAuth sign-in via deep-link callback.
     * The result is delivered asynchronously through [authState].
     */
    suspend fun signInWithLinkedIn(): NetworkResult<Unit> = safeApiCall {
        auth.signInWith(LinkedIn)
    }

    /**
     * Signs out the current user and clears the session.
     */
    suspend fun signOut() {
        runCatching { auth.signOut() }
            .onFailure { Timber.e(it, "Error during signOut") }
    }

    /**
     * Sends a password reset email to the given [email] address.
     * Uses Supabase Auth's resetPasswordForEmail API.
     * The redirect URL points to the app's deep-link scheme.
     */
    suspend fun resetPasswordForEmail(email: String): NetworkResult<Unit> = safeApiCall {
        auth.resetPasswordForEmail(
            email = email,
            redirectUrl = "forgecircle://reset-password",
        )
    }

    /**
     * Updates the current user's password. Requires an active session
     * (user must have clicked the reset link and be authenticated via
     * the recovery token).
     */
    suspend fun updatePassword(newPassword: String): NetworkResult<Unit> = safeApiCall {
        auth.updateUser {
            password = newPassword
        }
    }

    /**
     * Refreshes the Supabase session. The [authState] flow will
     * automatically re-emit if the session status changes.
     */
    suspend fun refreshSession() {
        runCatching { auth.refreshCurrentSession() }
            .onFailure { Timber.e(it, "Error refreshing session") }
    }

    // ── Profile access ─────────────────────────────────────────────────────

    /**
     * Fetches the current user's profile from the `profiles` table.
     * Returns `null` if no session is active or no profile row exists.
     */
    suspend fun getCurrentProfile(): Profile? {
        val userId = auth.currentUserOrNull()?.id ?: return null
        return runCatching {
            postgrest.from("profiles")
                .select {
                    filter { eq("id", userId) }
                }
                .decodeSingleOrNull<Profile>()
        }.onFailure { Timber.e(it, "Error fetching profile") }
            .getOrNull()
    }

    /**
     * Updates the current user's profile with the given [updates] map.
     * Returns the updated [Profile] or an error.
     */
    suspend fun updateProfile(updates: Map<String, Any?>): NetworkResult<Profile> {
        val userId = auth.currentUserOrNull()?.id
            ?: return NetworkResult.Error(
                NetworkError.AuthError("No active session"),
            )

        return safeApiCall {
            postgrest.from("profiles")
                .update(
                    {
                        updates.forEach { (key, value) ->
                            set(key.camelToSnakeCase(), value.toJsonElement())
                        }
                    },
                ) {
                    select()
                    filter { eq("id", userId) }
                }
                .decodeSingle<Profile>()
        }
    }

    // ── Internal helpers ───────────────────────────────────────────────────

    /**
     * Maps a [SessionStatus] to an [AuthState] flow, fetching the profile
     * when the session is authenticated.
     */
    private fun resolveAuthState(status: SessionStatus): Flow<AuthState> = flow {
        when (status) {
            is SessionStatus.Initializing -> emit(AuthState.Loading)
            is SessionStatus.RefreshFailure -> emit(AuthState.Loading)
            is SessionStatus.NotAuthenticated -> emit(AuthState.Unauthenticated)
            is SessionStatus.Authenticated -> emit(deriveAuthenticatedState(status))
        }
    }

    /**
     * Fetches the profile for an authenticated session and derives the
     * appropriate [AuthState] variant (Authenticated, NeedsOnboarding,
     * PendingApproval, or Rejected).
     *
     * Approval logic mirrors the web app's `AuthContext`:
     * - `approvalStatus == "rejected"` or `isBlocked == true` → [AuthState.Rejected]
     * - `approvalStatus == "pending"` and not admin-like → [AuthState.PendingApproval]
     * - Otherwise → [AuthState.Authenticated] with full permissions
     */
    private suspend fun deriveAuthenticatedState(
        status: SessionStatus.Authenticated,
    ): AuthState {
        val userId = status.session.user?.id ?: return AuthState.Loading
        val email = status.session.user?.email ?: ""

        // Load feature flags when a session becomes active
        featureFlagManager.loadFlags()

        val profile = getCurrentProfile()
            ?: return AuthState.NeedsOnboarding(userId)

        // Check rejection / blocked status
        if (profile.approvalStatus.equals("rejected", ignoreCase = true) || profile.isBlocked) {
            return AuthState.Rejected(userId, null)
        }

        // Check approval status — admin-like roles are always fully approved
        val role = AppRole.fromString(profile.role)

        if (profile.approvalStatus.equals("pending", ignoreCase = true) && !role.isAdminLike) {
            return AuthState.PendingApproval(userId, email)
        }

        val permissions = Permissions.forRole(role)

        return AuthState.Authenticated(
            userId = userId,
            email = email,
            profile = profile,
            role = role,
            permissions = permissions,
        )
    }

    // ── Utilities ──────────────────────────────────────────────────────────

    /** Converts a string map to a Supabase-compatible [JsonObject]. */
    private fun Map<String, String>.toJsonObject(): JsonObject = JsonObject(
        mapValues { JsonPrimitive(it.value) },
    )
}
