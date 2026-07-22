package com.forgecircle.app.auth

import android.content.Intent
import android.net.Uri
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

        // Validate the incoming intent to prevent malicious intent injection
        val data: Uri? = intent?.data
        if (data == null || data.scheme != "forgecircle" || data.host != "auth-callback") {
            // Invalid or malicious intent — reject silently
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
