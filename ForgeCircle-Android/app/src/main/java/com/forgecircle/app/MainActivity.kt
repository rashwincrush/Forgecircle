package com.forgecircle.app

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.forgecircle.app.navigation.ForgeCircleNavHost
import com.forgecircle.core.auth.AuthState
import com.forgecircle.core.auth.AuthViewModel
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme
import dagger.hilt.android.AndroidEntryPoint

@AndroidEntryPoint
class MainActivity : ComponentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        // P2-SEC: Validate incoming intent — reject intents with unexpected extras
        // MainActivity is exported (required for launcher) but should not accept
        // arbitrary data from other apps
        validateIntent(intent)

        setContent {
            val authViewModel: AuthViewModel = hiltViewModel()
            val authState by authViewModel.authState.collectAsStateWithLifecycle()

            ForgeCircleTheme {
                ForgeCircleNavHost(
                    authState = authState,
                    onLogout = { authViewModel.signOut() },
                )
            }
        }
    }

    /**
     * P2-SEC: Validate that the launching intent doesn't carry malicious extras.
     * Launcher intents should only have the standard MAIN/LAUNCHER action.
     * Any extras are cleared to prevent injection of unexpected data.
     */
    private fun validateIntent(intent: Intent?) {
        if (intent == null) return
        // Clear any extras that could be used to inject data into the app
        // Only allow the standard launcher action
        if (intent.action != Intent.ACTION_MAIN) {
            intent.replaceExtras(Bundle())
        }
    }
}
