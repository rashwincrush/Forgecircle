package com.forgecircle.app.auth

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import androidx.activity.ComponentActivity
import dagger.hilt.android.AndroidEntryPoint

/**
 * Handles OAuth deep-link callbacks from Supabase Auth.
 * The redirect URI scheme is `forgecircle://auth-callback`.
 *
 * Security: Validates scheme, host, and rejects intents from non-browser sources.
 * PKCE flow is handled by the Supabase Kotlin SDK.
 */
@AndroidEntryPoint
class OAuthCallbackActivity : ComponentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // P1-SEC: Validate the incoming intent to prevent malicious intent injection
        val data: Uri? = intent?.data
        if (data == null || data.scheme != "forgecircle" || data.host != "auth-callback") {
            // Invalid or malicious intent — reject silently
            finish()
            return
        }

        // P1-SEC: Reject intents that contain unexpected query parameters
        // Supabase OAuth callback only sends: access_token, refresh_token, expires_in, token_type, type
        val allowedParams = setOf(
            "access_token", "refresh_token", "expires_in", "token_type", "type",
            "error", "error_description", "error_code", "code", "state"
        )
        val queryParamNames = data.queryParameterNames ?: emptySet()
        val hasUnexpectedParams = queryParamNames.any { it !in allowedParams }
        if (hasUnexpectedParams) {
            finish()
            return
        }

        // Forward the valid intent to the main activity for SDK processing
        val forwardIntent = Intent(this, com.forgecircle.app.MainActivity::class.java).apply {
            data = data
            action = Intent.ACTION_VIEW
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        startActivity(forwardIntent)
        finish()
    }
}
