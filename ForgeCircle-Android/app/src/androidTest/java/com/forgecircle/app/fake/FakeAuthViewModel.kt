package com.forgecircle.app.fake

import com.forgecircle.core.auth.AuthViewModel
import com.forgecircle.core.auth.FeatureFlagManager
import com.forgecircle.core.auth.SessionManager
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.mockk.mockk

/**
 * Builds an [AuthViewModel] backed by relaxed Supabase mocks for use in
 * Compose UI tests. No network calls are made.
 */
fun fakeAuthViewModel(): AuthViewModel {
    val postgrest: Postgrest = mockk(relaxed = true)
    val auth: Auth = mockk(relaxed = true)
    val sessionManager = SessionManager(
        auth = auth,
        postgrest = postgrest,
        featureFlagManager = FeatureFlagManager(postgrest),
    )
    return AuthViewModel(sessionManager)
}
