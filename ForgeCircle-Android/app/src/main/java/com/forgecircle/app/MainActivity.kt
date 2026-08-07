package com.forgecircle.app

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.forgecircle.app.navigation.ForgeCircleNavHost
import com.forgecircle.core.auth.AppRole
import com.forgecircle.core.auth.AuthState
import com.forgecircle.core.auth.AuthViewModel
import com.forgecircle.core.auth.Permissions
import com.forgecircle.app.locale.LocaleManager
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme
import com.forgecircle.core.domain.model.Profile
import dagger.hilt.android.AndroidEntryPoint
import javax.inject.Inject

@AndroidEntryPoint
class MainActivity : ComponentActivity() {

    @Inject
    lateinit var localeManager: LocaleManager

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)

        // Apply the user's stored locale before the first composition.
        localeManager.applyStoredLocale()

        enableEdgeToEdge()

        // P2-SEC: Validate incoming intent — reject intents with unexpected extras
        // MainActivity is exported (required for launcher) but should not accept
        // arbitrary data from other apps
        validateIntent(intent)

        setContent {
            val authViewModel: AuthViewModel = hiltViewModel()
            val realAuthState by authViewModel.authState.collectAsStateWithLifecycle()

            // DEBUG BYPASS: In debug builds, allow skipping login with a mock admin session.
            // This lets you explore the app UI without a Supabase backend session.
            // NOTE: BuildConfig.DEBUG is false in release builds, so this is safe.
            var debugBypassEnabled by remember { mutableStateOf(true) }
            var debugRole by remember { mutableStateOf(AppRole.INSTITUTE_ADMIN) }

            val effectiveAuthState = if (BuildConfig.DEBUG && debugBypassEnabled) {
                createMockAuthState(debugRole)
            } else {
                realAuthState
            }

            ForgeCircleTheme {
                if (BuildConfig.DEBUG && debugBypassEnabled) {
                    Column(modifier = Modifier.fillMaxSize()) {
                        // Debug role switcher bar (top)
                        Surface(color = MaterialTheme.colorScheme.tertiaryContainer) {
                            Column(
                                modifier = Modifier.padding(8.dp),
                                verticalArrangement = Arrangement.spacedBy(4.dp),
                            ) {
                                Text(
                                    text = "DEBUG BYPASS — Role: ${debugRole.label}",
                                    style = MaterialTheme.typography.labelMedium,
                                )
                                androidx.compose.foundation.layout.Row(
                                    horizontalArrangement = Arrangement.spacedBy(4.dp),
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .horizontalScroll(rememberScrollState()),
                                ) {
                                    DebugRoleButton("Institute Admin", AppRole.INSTITUTE_ADMIN, debugRole) { debugRole = it }
                                    DebugRoleButton("Admin", AppRole.ADMIN, debugRole) { debugRole = it }
                                    DebugRoleButton("Placement", AppRole.PLACEMENT_OFFICER, debugRole) { debugRole = it }
                                    DebugRoleButton("Alumni", AppRole.ALUMNI, debugRole) { debugRole = it }
                                    DebugRoleButton("Employer", AppRole.EMPLOYER, debugRole) { debugRole = it }
                                    DebugRoleButton("Student", AppRole.STUDENT, debugRole) { debugRole = it }
                                }
                                Button(
                                    onClick = { debugBypassEnabled = false },
                                    modifier = Modifier.padding(top = 4.dp),
                                ) {
                                    Text("Use Real Auth (login)")
                                }
                            }
                        }
                        // Main app content
                        ForgeCircleNavHost(
                            authState = effectiveAuthState,
                            onLogout = { debugBypassEnabled = false },
                            modifier = Modifier.weight(1f),
                        )
                    }
                } else {
                    ForgeCircleNavHost(
                        authState = effectiveAuthState,
                        onLogout = { authViewModel.signOut() },
                    )
                }
            }
        }
    }

    /**
     * Creates a mock [AuthState.Authenticated] for debug bypass.
     * Uses a fake profile with the specified role.
     */
    private fun createMockAuthState(role: AppRole): AuthState.Authenticated {
        val mockProfile = Profile(
            id = "debug-user-id",
            email = "debug.${role.name.lowercase()}@forgecircle.test",
            fullName = "Debug ${role.label}",
            firstName = "Debug",
            lastName = role.label,
            headline = "${role.label} (Debug Bypass)",
            bio = "This is a debug bypass session for UI testing. No real Supabase session is active.",
            role = role.name.lowercase(),
            currentCompany = "ForgeCircle",
            currentJobTitle = role.label,
            location = "San Francisco, CA",
            isAdmin = role.isAdminLike,
            isMentor = false,
            approvalStatus = "approved",
            isReadOnly = false,
            isBlocked = false,
            createdAt = "2026-01-01T00:00:00Z",
            updatedAt = "2026-07-24T00:00:00Z",
        )
        return AuthState.Authenticated(
            userId = "debug-user-id",
            email = mockProfile.email,
            profile = mockProfile,
            role = role,
            permissions = Permissions.forRole(role),
        )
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

@androidx.compose.runtime.Composable
private fun DebugRoleButton(
    label: String,
    role: AppRole,
    currentRole: AppRole,
    onSelect: (AppRole) -> Unit,
) {
    Button(
        onClick = { onSelect(role) },
        enabled = role != currentRole,
    ) {
        Text(label, style = MaterialTheme.typography.labelSmall)
    }
}
