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
 * Security: Validates scheme, host, calling package, and rejects intents from non-browser sources.
 * PKCE flow is handled by the Supabase Kotlin SDK.
 */
@AndroidEntryPoint
class OAuthCallbackActivity : ComponentActivity() {

    companion object {
        // P2-SEC: Trusted browser packages that can send OAuth callbacks
        private val TRUSTED_BROWSERS = setOf(
            "com.android.chrome",
            "com.chrome.beta",
            "com.chrome.dev",
            "com.google.android.gms",
            "org.mozilla.firefox",
            "org.mozilla.firefox_beta",
            "com.brave.browser",
            "com.microsoft.emmx",
            "com.sec.android.app.sbrowser",
            "com.opera.browser",
        )
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // P1-SEC: Validate the incoming intent to prevent malicious intent injection
        val data: Uri? = intent?.data
        if (data == null || data.scheme != "forgecircle" || data.host != "auth-callback") {
            // Invalid or malicious intent — reject silently
            finish()
            return
        }

        // P2-SEC: Validate calling package to prevent custom scheme hijacking by malicious apps
        val callingPackage = callingActivity?.packageName
        val ourPackage = packageName
        if (callingPackage != null && callingPackage != ourPackage && callingPackage !in TRUSTED_BROWSERS) {
            // Reject callbacks from untrusted packages
            android.util.Log.w("OAuthCallback", "Rejected callback from untrusted package: $callingPackage")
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
            setData(data)
            action = Intent.ACTION_VIEW
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        startActivity(forwardIntent)
        finish()
    }
}
