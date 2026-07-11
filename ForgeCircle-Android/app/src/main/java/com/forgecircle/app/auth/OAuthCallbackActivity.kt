package com.forgecircle.app.auth

import android.os.Bundle
import androidx.activity.ComponentActivity
import dagger.hilt.android.AndroidEntryPoint

/**
 * Handles OAuth deep-link callbacks from Supabase Auth.
 * The redirect URI scheme is `forgecircle://auth-callback`.
 */
@AndroidEntryPoint
class OAuthCallbackActivity : ComponentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The Supabase Kotlin SDK handles the deep link automatically
        // when configured with the correct redirect URL.
        // This activity exists to capture the intent and forward it.
        finish()
    }
}
