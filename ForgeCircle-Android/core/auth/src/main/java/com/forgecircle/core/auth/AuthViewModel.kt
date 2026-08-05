package com.forgecircle.core.auth

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import javax.inject.Inject

/**
 * Exposes authentication state to the UI via a [StateFlow].
 *
 * The UI (Compose screens) collects [authState] and renders the
 * appropriate screen for each [AuthState] variant. All auth actions
 * are fire-and-forget — results propagate through the state flow.
 */
@HiltViewModel
class AuthViewModel @Inject constructor(
    private val sessionManager: SessionManager,
) : ViewModel() {

    /**
     * The current [AuthState], started with [SharingStarted.WhileSubscribed]
     * so that the underlying Supabase session observer is only active while
     * the UI is visible.
     */
    val authState: StateFlow<AuthState> = sessionManager.authState
        .stateIn(
            scope = viewModelScope,
            started = SharingStarted.WhileSubscribed(5000),
            initialValue = AuthState.Loading,
        )

    /** Signs in with email and password. */
    fun signIn(email: String, password: String) = viewModelScope.launch {
        sessionManager.signInWithEmail(email, password)
    }

    /** Signs up with email, password, and metadata. */
    fun signUp(email: String, password: String, metadata: Map<String, String>) =
        viewModelScope.launch {
            sessionManager.signUpWithEmail(email, password, metadata)
        }

    /** Initiates Google OAuth sign-in. */
    fun signInWithGoogle() = viewModelScope.launch {
        sessionManager.signInWithGoogle()
    }

    /** Initiates LinkedIn OAuth sign-in. */
    fun signInWithLinkedIn() = viewModelScope.launch {
        sessionManager.signInWithLinkedIn()
    }

    /** Signs out the current user. */
    fun signOut() = viewModelScope.launch {
        sessionManager.signOut()
    }

    /** Sends a password reset email. */
    fun resetPassword(email: String) = viewModelScope.launch {
        sessionManager.resetPasswordForEmail(email)
    }

    /** Updates the current user's password (requires recovery session). */
    fun updatePassword(newPassword: String) = viewModelScope.launch {
        sessionManager.updatePassword(newPassword)
    }
}
