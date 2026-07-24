package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.navigation.NavHostController
import com.forgecircle.core.auth.AppRole
import com.forgecircle.core.auth.AuthState
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * Root scaffold for the authenticated ForgeCircle app.
 *
 * Phase 1: minimal scaffold with a top bar. Bottom navigation and role-aware
 * navigation rail will be added as feature modules are implemented.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ForgeCircleScaffold(
    navController: NavHostController,
    authState: AuthState.Authenticated,
    onLogout: () -> Unit,
    content: @Composable (PaddingValues) -> Unit,
) {
    val roleLabel = when (authState.role) {
        AppRole.SUPER_ADMIN -> "Super Admin"
        AppRole.ADMIN -> "Admin"
        AppRole.PLACEMENT_OFFICER -> "Placement"
        AppRole.EMPLOYER -> "Employer"
        AppRole.STUDENT -> "Student"
        AppRole.ALUMNI -> "Alumni"
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("ForgeCircle — $roleLabel") },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = ForgeCircleTheme.colors.primary,
                    titleContentColor = ForgeCircleTheme.colors.white,
                ),
                actions = {
                    ForgeCircleButton(
                        label = "Logout",
                        onClick = onLogout,
                        variant = ForgeCircleButtonVariant.TEXT,
                    )
                },
            )
        },
    ) { innerPadding ->
        content(innerPadding)
    }
}
