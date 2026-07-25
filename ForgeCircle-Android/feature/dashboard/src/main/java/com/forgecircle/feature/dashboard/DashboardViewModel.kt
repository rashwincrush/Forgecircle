package com.forgecircle.feature.dashboard

import androidx.lifecycle.ViewModel
import com.forgecircle.core.auth.AppRole
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import javax.inject.Inject

/**
 * A single stat card on the dashboard.
 *
 * @param label  Short label (e.g. "Open Jobs").
 * @param value  Display value (e.g. "42" or "3 unread").
 * @param icon   Material icon name key — mapped in the composable.
 * @param tint   Tint color key: "primary", "success", "warning", "info", "danger".
 * @param route  Optional navigation route when the card is tapped.
 */
data class DashboardStat(
    val label: String,
    val value: String,
    val icon: String,
    val tint: String = "primary",
    val route: String? = null,
)

/**
 * A quick-action button on the dashboard.
 */
data class DashboardQuickAction(
    val label: String,
    val icon: String,
    val route: String,
)

/**
 * UI state for the dashboard screen.
 */
data class DashboardUiState(
    val stats: List<DashboardStat> = emptyList(),
    val quickActions: List<DashboardQuickAction> = emptyList(),
    val welcomeMessage: String = "",
    val isLoading: Boolean = false,
)

/**
 * ViewModel for the dashboard feature.
 *
 * Phase 1: serves mock data so the dashboard is functional without a
 * Supabase backend session. Future iterations will fetch real counts
 * from core repositories.
 */
@HiltViewModel
class DashboardViewModel @Inject constructor() : ViewModel() {

    private val _uiState = MutableStateFlow(DashboardUiState())
    val uiState: StateFlow<DashboardUiState> = _uiState.asStateFlow()

    /**
     * Loads dashboard data for the given [role] and [displayName].
     * Called from the composable via LaunchedEffect.
     */
    fun loadForRole(role: AppRole, displayName: String) {
        _uiState.value = DashboardUiState(
            welcomeMessage = "Welcome back, $displayName",
            stats = mockStatsForRole(role),
            quickActions = mockQuickActionsForRole(role),
            isLoading = false,
        )
    }

    // ── Mock data (role-aware) ────────────────────────────────────

    private fun mockStatsForRole(role: AppRole): List<DashboardStat> {
        return when (role) {
            AppRole.STUDENT -> listOf(
                DashboardStat("Open Jobs", "128", "work", "primary", "jobs"),
                DashboardStat("Upcoming Events", "7", "event", "info", "events"),
                DashboardStat("Placement Drives", "5", "school", "success", "placement/drives"),
                DashboardStat("Unread Messages", "3", "message", "warning", "messages"),
            )
            AppRole.ALUMNI -> listOf(
                DashboardStat("Open Jobs", "128", "work", "primary", "jobs"),
                DashboardStat("Upcoming Events", "7", "event", "info", "events"),
                DashboardStat("Mentorship Requests", "2", "handshake", "success", "mentorship"),
                DashboardStat("Unread Messages", "5", "message", "warning", "messages"),
            )
            AppRole.EMPLOYER -> listOf(
                DashboardStat("Active Postings", "12", "work", "primary", "jobs"),
                DashboardStat("Total Applicants", "87", "people", "info", "jobs"),
                DashboardStat("Upcoming Events", "3", "event", "success", "events"),
                DashboardStat("Unread Messages", "8", "message", "warning", "messages"),
            )
            AppRole.PLACEMENT_OFFICER -> listOf(
                DashboardStat("Active Drives", "5", "school", "primary", "placement/drives"),
                DashboardStat("Companies", "23", "business", "info", "admin/companies"),
                DashboardStat("Placed Students", "142", "people", "success", "admin/outcomes"),
                DashboardStat("Pending Approvals", "4", "notification", "warning", "admin/worklist"),
            )
            AppRole.ADMIN, AppRole.SUPER_ADMIN -> listOf(
                DashboardStat("Total Users", "1,247", "people", "primary", "admin/users"),
                DashboardStat("Pending Approvals", "12", "apps", "warning", "admin/worklist"),
                DashboardStat("Active Jobs", "128", "work", "info", "jobs"),
                DashboardStat("Upcoming Events", "7", "event", "success", "events"),
                DashboardStat("Reported Issues", "3", "shield", "danger", "admin/support"),
                DashboardStat("Unread Messages", "15", "message", "warning", "messages"),
            )
        }
    }

    private fun mockQuickActionsForRole(role: AppRole): List<DashboardQuickAction> {
        return when (role) {
            AppRole.STUDENT -> listOf(
                DashboardQuickAction("Browse Jobs", "work", "jobs"),
                DashboardQuickAction("Find Mentor", "handshake", "mentorship"),
                DashboardQuickAction("Upcoming Events", "event", "events"),
            )
            AppRole.ALUMNI -> listOf(
                DashboardQuickAction("Post a Job", "work", "jobs"),
                DashboardQuickAction("Become a Mentor", "handshake", "mentorship"),
                DashboardQuickAction("Alumni Giving", "volunteer", "alumni_giving"),
            )
            AppRole.EMPLOYER -> listOf(
                DashboardQuickAction("Post a Job", "work", "jobs/post"),
                DashboardQuickAction("View Applicants", "people", "jobs"),
                DashboardQuickAction("Company Profile", "business", "company"),
            )
            AppRole.PLACEMENT_OFFICER -> listOf(
                DashboardQuickAction("New Drive", "school", "admin/placement-drives"),
                DashboardQuickAction("Add Company", "business", "admin/companies"),
                DashboardQuickAction("View Outcomes", "dashboard", "admin/outcomes"),
            )
            AppRole.ADMIN, AppRole.SUPER_ADMIN -> listOf(
                DashboardQuickAction("Approval Worklist", "apps", "admin/worklist"),
                DashboardQuickAction("Manage Users", "people", "admin/users"),
                DashboardQuickAction("Analytics", "dashboard", "admin/analytics"),
            )
        }
    }
}
