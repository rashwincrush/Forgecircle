package com.forgecircle.app.navigation

import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Message
import androidx.compose.material.icons.filled.Apps
import androidx.compose.material.icons.filled.Badge
import androidx.compose.material.icons.filled.Business
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.Dashboard
import androidx.compose.material.icons.filled.Group
import androidx.compose.material.icons.filled.Handshake
import androidx.compose.material.icons.filled.Newspaper
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.People
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.School
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Shield
import androidx.compose.material.icons.filled.VolunteerActivism
import androidx.compose.material.icons.filled.Work
import androidx.compose.ui.graphics.vector.ImageVector
import com.forgecircle.core.auth.AppRole

/**
 * A navigation destination shown in the bottom bar or drawer.
 *
 * @param route  Matches [Routes] constants used by the NavHost.
 * @param label  Human-readable label.
 * @param icon   Material icon vector.
 * @param roles  Roles that can see this destination. `null` = all roles.
 */
data class AppNavDestination(
    val route: String,
    val label: String,
    val icon: ImageVector,
    val roles: Set<AppRole>? = null,
)

/**
 * Primary destinations shown in the bottom navigation bar.
 *
 * Chosen for thumb-zone reachability (MobileFirstInteractionDesigner):
 * the 5 most-accessed screens for all roles.
 */
val PRIMARY_DESTINATIONS: List<AppNavDestination> = listOf(
    AppNavDestination(
        route = Routes.DASHBOARD,
        label = "Home",
        icon = Icons.Filled.Dashboard,
    ),
    AppNavDestination(
        route = Routes.DIRECTORY,
        label = "Directory",
        icon = Icons.Filled.People,
    ),
    AppNavDestination(
        route = Routes.JOBS,
        label = "Jobs",
        icon = Icons.Filled.Work,
    ),
    AppNavDestination(
        route = Routes.EVENTS,
        label = "Events",
        icon = Icons.Filled.CalendarMonth,
    ),
    AppNavDestination(
        route = Routes.MESSAGES,
        label = "Messages",
        icon = Icons.AutoMirrored.Filled.Message,
    ),
)

/**
 * Secondary destinations shown in the navigation drawer.
 *
 * Grouped into sections for wayfinding (NavigationMemoryAuditor):
 * Communities, Career, Account, and Admin (role-gated).
 */
data class NavDrawerSection(
    val title: String,
    val items: List<AppNavDestination>,
)

fun drawerSectionsForRole(role: AppRole): List<NavDrawerSection> {
    val sections = mutableListOf<NavDrawerSection>()

    // ── Communities ──────────────────────────────────────────────
    sections += NavDrawerSection(
        title = "Communities",
        items = listOf(
            AppNavDestination(Routes.GROUPS, "Groups", Icons.Filled.Group),
            AppNavDestination(Routes.NEWS, "News", Icons.Filled.Newspaper),
            AppNavDestination(Routes.NOTIFICATIONS, "Notifications", Icons.Filled.Notifications),
        ),
    )

    // ── Career ───────────────────────────────────────────────────
    val careerItems = mutableListOf<AppNavDestination>(
        AppNavDestination(Routes.MENTORSHIP, "Mentorship", Icons.Filled.Handshake),
        AppNavDestination(Routes.ALUMNI_GIVING, "Alumni Giving", Icons.Filled.VolunteerActivism),
    )
    // Placement is relevant for students and placement staff
    if (role == AppRole.STUDENT || role.isPlacementStaff) {
        careerItems += AppNavDestination(Routes.PLACEMENT_DRIVES, "Placement", Icons.Filled.School)
    }
    // Company profile is relevant for employers
    if (role == AppRole.EMPLOYER) {
        careerItems += AppNavDestination(Routes.COMPANY, "Company", Icons.Filled.Business)
    }
    sections += NavDrawerSection("Career", careerItems)

    // ── Account ──────────────────────────────────────────────────
    sections += NavDrawerSection(
        title = "Account",
        items = listOf(
            AppNavDestination(Routes.PROFILE, "Profile", Icons.Filled.Person),
            AppNavDestination(Routes.NOTIFICATION_SETTINGS, "Settings", Icons.Filled.Settings),
            AppNavDestination(Routes.HELP, "Help", Icons.Filled.Badge),
        ),
    )

    // ── Admin (role-gated) ───────────────────────────────────────
    if (role.isAdminLike) {
        sections += NavDrawerSection(
            title = "Admin Console",
            items = listOf(
                AppNavDestination(Routes.ADMIN_WORKLIST, "Worklist", Icons.Filled.Apps),
                AppNavDestination(Routes.ADMIN_USERS, "Users", Icons.Filled.People),
                AppNavDestination(Routes.ADMIN_COMPANIES, "Companies", Icons.Filled.Business),
                AppNavDestination(Routes.ADMIN_DRIVES, "Drives", Icons.Filled.School),
                AppNavDestination(Routes.ADMIN_ANALYTICS, "Analytics", Icons.Filled.Dashboard),
                AppNavDestination(Routes.ADMIN_SETTINGS, "Settings", Icons.Filled.Shield),
            ),
        )
    }

    return sections
}
