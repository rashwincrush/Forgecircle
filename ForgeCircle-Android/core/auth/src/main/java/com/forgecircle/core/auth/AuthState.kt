package com.forgecircle.core.auth

import com.forgecircle.core.domain.model.Profile

/**
 * Represents the complete authentication state of the app.
 *
 * The UI layer observes a [StateFlow] of [AuthState] and renders the
 * appropriate screen for each variant:
 *
 * - [Loading]           — splash / spinner while session is being restored
 * - [Unauthenticated]   — login screen
 * - [NeedsOnboarding]   — profile setup flow for new users
 * - [PendingApproval]   — "awaiting approval" screen
 * - [Rejected]          — "account rejected" screen with optional reason
 * - [Authenticated]     — main app with full profile, role, and permissions
 */
sealed class AuthState {

    /** Session is being restored or initialised. */
    data object Loading : AuthState()

    /** No active session — user must sign in. */
    data object Unauthenticated : AuthState()

    /** User exists in Supabase Auth but has no profile row yet. */
    data class NeedsOnboarding(val userId: String) : AuthState()

    /** Profile exists but is awaiting admin approval. */
    data class PendingApproval(val userId: String, val email: String) : AuthState()

    /** Profile was rejected by an admin. [reason] may be null. */
    data class Rejected(val userId: String, val reason: String?) : AuthState()

    /** Fully authenticated with a loaded profile and derived permissions. */
    data class Authenticated(
        val userId: String,
        val email: String,
        val profile: Profile,
        val role: AppRole,
        val permissions: Set<String>,
    ) : AuthState()
}
