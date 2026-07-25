package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.layout.systemBars
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Menu
import androidx.compose.material.icons.filled.Person
import androidx.compose.material3.DrawerState
import androidx.compose.material3.DrawerValue
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalDrawerSheet
import androidx.compose.material3.ModalNavigationDrawer
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.NavigationDrawerItem
import androidx.compose.material3.NavigationDrawerItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.rememberDrawerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.navigation.NavHostController
import androidx.navigation.compose.currentBackStackEntryAsState
import com.forgecircle.core.auth.AppRole
import com.forgecircle.core.auth.AuthState
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme
import kotlinx.coroutines.launch

/**
 * A single destination shown in the bottom bar or drawer.
 *
 * Kept in the design-system module so the scaffold is self-contained.
 * The app module provides concrete lists via [ForgeCircleScaffold] parameters.
 */
data class ScaffoldDestination(
    val route: String,
    val label: String,
    val icon: ImageVector,
)

/**
 * A titled group of drawer destinations.
 */
data class ScaffoldDrawerSection(
    val title: String,
    val items: List<ScaffoldDestination>,
)

/**
 * Root scaffold for the authenticated ForgeCircle app.
 *
 * Provides:
 * - A [ModalNavigationDrawer] for secondary destinations (role-aware).
 * - A [TopAppBar] with a menu icon, role label, and logout action.
 * - A [NavigationBar] (bottom) for the 5 primary destinations.
 *
 * The caller supplies the primary destinations, drawer sections, and
 * a navigation callback so the scaffold stays decoupled from route constants.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ForgeCircleScaffold(
    navController: NavHostController,
    authState: AuthState.Authenticated,
    onLogout: () -> Unit,
    primaryDestinations: List<ScaffoldDestination>,
    drawerSections: List<ScaffoldDrawerSection>,
    onNavigate: (String) -> Unit,
    content: @Composable (PaddingValues) -> Unit,
) {
    val colors = ForgeCircleTheme.colors
    val drawerState = rememberDrawerState(DrawerValue.Closed)
    val scope = rememberCoroutineScope()

    // Track the current route to highlight the active destination.
    val navBackStackEntry by navController.currentBackStackEntryAsState()
    val currentRoute = navBackStackEntry?.destination?.route

    val roleLabel = authState.role.label

    ModalNavigationDrawer(
        drawerState = drawerState,
        drawerContent = {
            ForgeCircleDrawerContent(
                sections = drawerSections,
                currentRoute = currentRoute,
                roleLabel = roleLabel,
                onNavigate = { route ->
                    onNavigate(route)
                    scope.launch { drawerState.close() }
                },
            )
        },
    ) {
        Scaffold(
            topBar = {
                TopAppBar(
                    title = { Text("ForgeCircle — $roleLabel") },
                    navigationIcon = {
                        IconButton(onClick = { scope.launch { drawerState.open() } }) {
                            Icon(
                                imageVector = Icons.Filled.Menu,
                                contentDescription = "Open navigation menu",
                                tint = colors.white,
                            )
                        }
                    },
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = colors.primary,
                        titleContentColor = colors.white,
                        navigationIconContentColor = colors.white,
                        actionIconContentColor = colors.white,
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
            bottomBar = {
                ForgeCircleBottomBar(
                    destinations = primaryDestinations,
                    currentRoute = currentRoute,
                    onNavigate = onNavigate,
                )
            },
        ) { innerPadding ->
            content(innerPadding)
        }
    }
}

// ── Bottom Navigation Bar ─────────────────────────────────────────

@Composable
private fun ForgeCircleBottomBar(
    destinations: List<ScaffoldDestination>,
    currentRoute: String?,
    onNavigate: (String) -> Unit,
) {
    val colors = ForgeCircleTheme.colors
    NavigationBar(
        containerColor = colors.surface,
        contentColor = colors.textBody,
        tonalElevation = 0.dp,
    ) {
        destinations.forEach { dest ->
            val selected = currentRoute == dest.route
            NavigationBarItem(
                selected = selected,
                onClick = { onNavigate(dest.route) },
                icon = { Icon(dest.icon, contentDescription = dest.label) },
                label = { Text(dest.label, maxLines = 1) },
                colors = NavigationBarItemDefaults.colors(
                    selectedIconColor = colors.primary,
                    selectedTextColor = colors.primary,
                    indicatorColor = colors.primaryLighter,
                    unselectedIconColor = colors.textLight,
                    unselectedTextColor = colors.textLight,
                ),
            )
        }
    }
}

// ── Navigation Drawer Content ─────────────────────────────────────

@Composable
private fun ForgeCircleDrawerContent(
    sections: List<ScaffoldDrawerSection>,
    currentRoute: String?,
    roleLabel: String,
    onNavigate: (String) -> Unit,
) {
    val colors = ForgeCircleTheme.colors
    ModalDrawerSheet(
        drawerContainerColor = colors.sidebarDark,
        drawerContentColor = colors.textOnDark,
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState()),
        ) {
        // Drawer header — brand + role
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(20.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                // Brand avatar circle
                androidx.compose.foundation.layout.Box(
                    modifier = Modifier
                        .width(40.dp)
                        .height(40.dp)
                        .clip(CircleShape)
                        .background(colors.primary),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        imageVector = Icons.Filled.Person,
                        contentDescription = null,
                        tint = colors.white,
                    )
                }
                Spacer(Modifier.width(12.dp))
                Column {
                    Text(
                        text = "ForgeCircle",
                        style = MaterialTheme.typography.titleMedium,
                        color = colors.white,
                        fontWeight = FontWeight.Bold,
                    )
                    Text(
                        text = roleLabel,
                        style = MaterialTheme.typography.bodySmall,
                        color = colors.textOnDarkMuted,
                    )
                }
            }
        }
        HorizontalDivider(color = colors.sidebarHover)

        sections.forEach { section ->
            Text(
                text = section.title.uppercase(),
                style = MaterialTheme.typography.labelSmall,
                color = colors.textOnDarkMuted,
                modifier = Modifier.padding(start = 20.dp, top = 16.dp, bottom = 4.dp),
            )
            section.items.forEach { dest ->
                val selected = currentRoute == dest.route
                NavigationDrawerItem(
                    label = { Text(dest.label, color = if (selected) colors.white else colors.textOnDark) },
                    icon = {
                        Icon(
                            dest.icon,
                            contentDescription = dest.label,
                            tint = if (selected) colors.sidebarActive else colors.textOnDarkMuted,
                        )
                    },
                    selected = selected,
                    onClick = { onNavigate(dest.route) },
                    colors = NavigationDrawerItemDefaults.colors(
                        selectedContainerColor = colors.sidebarHover,
                        unselectedContainerColor = androidx.compose.ui.graphics.Color.Transparent,
                    ),
                    modifier = Modifier.padding(horizontal = 12.dp, vertical = 2.dp),
                )
            }
        }
        Spacer(Modifier.height(16.dp))
        } // end scrollable Column
    }
}
