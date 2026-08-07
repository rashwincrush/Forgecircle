package com.forgecircle.feature.dashboard

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.forgecircle.core.auth.AppRole
import com.forgecircle.core.domain.repository.AdminRepository
import com.forgecircle.core.domain.repository.CompanyRepository
import com.forgecircle.core.domain.repository.EventRepository
import com.forgecircle.core.domain.repository.JobRepository
import com.forgecircle.core.domain.repository.MentorshipRepository
import com.forgecircle.core.domain.repository.NotificationRepository
import com.forgecircle.core.domain.repository.PlacementRepository
import com.forgecircle.core.domain.repository.SupportRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import timber.log.Timber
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
 * Fetches real counts from core repositories via Supabase. Falls back
 * to placeholder values ("—") if a repository call fails, so the
 * dashboard always renders even if the backend is unreachable.
 */
@HiltViewModel
class DashboardViewModel @Inject constructor(
    private val jobRepository: JobRepository,
    private val eventRepository: EventRepository,
    private val notificationRepository: NotificationRepository,
    private val mentorshipRepository: MentorshipRepository,
    private val adminRepository: AdminRepository,
    private val placementRepository: PlacementRepository,
    private val companyRepository: CompanyRepository,
    private val supportRepository: SupportRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(DashboardUiState())
    val uiState: StateFlow<DashboardUiState> = _uiState.asStateFlow()

    /**
     * Loads dashboard data for the given [role] and [displayName].
     * Called from the composable via LaunchedEffect.
     */
    fun loadForRole(role: AppRole, displayName: String) {
        _uiState.value = DashboardUiState(
            welcomeMessage = "Welcome back, $displayName",
            stats = placeholderStatsForRole(role),
            quickActions = quickActionsForRole(role),
            isLoading = true,
        )

        viewModelScope.launch {
            val stats = fetchRealStatsForRole(role)
            _uiState.value = DashboardUiState(
                welcomeMessage = "Welcome back, $displayName",
                stats = stats,
                quickActions = quickActionsForRole(role),
                isLoading = false,
            )
        }
    }

    // ── Real data fetching ────────────────────────────────────────

    private suspend fun fetchRealStatsForRole(role: AppRole): List<DashboardStat> {
        return when (role) {
            AppRole.STUDENT -> listOf(
                DashboardStat("Open Jobs", fetchJobCount(), "work", "primary", "jobs"),
                DashboardStat("Upcoming Events", fetchEventCount(), "event", "info", "events"),
                DashboardStat("Placement Drives", fetchPlacementDriveCount(), "school", "success", "placement/drives"),
                DashboardStat("Unread Messages", fetchUnreadCount(), "message", "warning", "messages"),
            )
            AppRole.ALUMNI -> listOf(
                DashboardStat("Open Jobs", fetchJobCount(), "work", "primary", "jobs"),
                DashboardStat("Upcoming Events", fetchEventCount(), "event", "info", "events"),
                DashboardStat("Mentorship Requests", fetchMentorshipRequestCount(), "handshake", "success", "mentorship"),
                DashboardStat("Unread Messages", fetchUnreadCount(), "message", "warning", "messages"),
            )
            AppRole.EMPLOYER -> listOf(
                DashboardStat("Active Postings", fetchJobCount(), "work", "primary", "jobs"),
                DashboardStat("Total Applicants", fetchTotalApplicants(), "people", "info", "jobs"),
                DashboardStat("Upcoming Events", fetchEventCount(), "event", "success", "events"),
                DashboardStat("Unread Messages", fetchUnreadCount(), "message", "warning", "messages"),
            )
            AppRole.PLACEMENT_OFFICER -> listOf(
                DashboardStat("Active Drives", fetchActiveDriveCount(), "school", "primary", "placement/drives"),
                DashboardStat("Companies", fetchCompanyCount(), "business", "info", "admin/companies"),
                DashboardStat("Placed Students", fetchPlacedStudentCount(), "people", "success", "admin/outcomes"),
                DashboardStat("Pending Approvals", fetchPendingApprovalCount(), "notification", "warning", "admin/worklist"),
            )
            AppRole.ADMIN, AppRole.INSTITUTE_ADMIN -> listOf(
                DashboardStat("Total Users", fetchTotalUserCount(), "people", "primary", "admin/users"),
                DashboardStat("Pending Approvals", fetchPendingApprovalCount(), "apps", "warning", "admin/worklist"),
                DashboardStat("Active Jobs", fetchJobCount(), "work", "info", "jobs"),
                DashboardStat("Upcoming Events", fetchEventCount(), "event", "success", "events"),
                DashboardStat("Reported Issues", fetchReportedIssueCount(), "shield", "danger", "admin/support"),
                DashboardStat("Unread Messages", fetchUnreadCount(), "message", "warning", "messages"),
            )
        }
    }

    private suspend fun fetchJobCount(): String {
        return try {
            val result = jobRepository.getJobs(limit = 1)
            result.totalCount.toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch job count")
            "—"
        }
    }

    private suspend fun fetchEventCount(): String {
        return try {
            val events = eventRepository.getEvents(limit = 1)
            events.totalCount.toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch event count")
            "—"
        }
    }

    private suspend fun fetchUnreadCount(): String {
        return try {
            val count = notificationRepository.getUnreadCount().first()
            count.toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch unread count")
            "—"
        }
    }

    private suspend fun fetchPlacementDriveCount(): String {
        return try {
            val result = placementRepository.getDrives(limit = 1)
            result.totalCount.toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch placement drive count")
            "—"
        }
    }

    private suspend fun fetchActiveDriveCount(): String {
        return try {
            val result = placementRepository.getDrives(status = "active", limit = 1)
            result.totalCount.toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch active drive count")
            "—"
        }
    }

    private suspend fun fetchCompanyCount(): String {
        return try {
            val result = companyRepository.getCompanies(limit = 1)
            result.totalCount.toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch company count")
            "—"
        }
    }

    private suspend fun fetchMentorshipRequestCount(): String {
        return try {
            val requests = mentorshipRepository.getRequestsToMe().first()
            requests.size.toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch mentorship request count")
            "—"
        }
    }

    private suspend fun fetchPendingApprovalCount(): String {
        return try {
            val worklist = adminRepository.getWorklist().first()
            worklist.size.toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch pending approval count")
            "—"
        }
    }

    private suspend fun fetchTotalUserCount(): String {
        return try {
            val result = adminRepository.getUsers(null, null, null, 0, 1)
            result.totalCount.toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch total user count")
            "—"
        }
    }

    private suspend fun fetchTotalApplicants(): String {
        return try {
            // Fetch employer's jobs, then sum applications across all of them
            val jobs = jobRepository.getJobs(limit = 50)
            var total = 0
            for (job in jobs.items) {
                val applicants = jobRepository.getJobApplications(job.id)
                total += applicants.size
            }
            total.toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch total applicants")
            "—"
        }
    }

    private suspend fun fetchPlacedStudentCount(): String {
        return try {
            // Fetch all drives, then count applicants with placed=true across drives
            val drives = placementRepository.getDrives(limit = 50)
            var placed = 0
            for (drive in drives.items) {
                val applicants = placementRepository.getDriveApplicants(drive.id)
                placed += applicants.count { it.placed }
            }
            placed.toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch placed student count")
            "—"
        }
    }

    private suspend fun fetchReportedIssueCount(): String {
        return try {
            supportRepository.getOpenTicketCount().toString()
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch reported issue count")
            "—"
        }
    }

    // ── Placeholder stats (shown while loading) ───────────────────

    private fun placeholderStatsForRole(role: AppRole): List<DashboardStat> {
        return when (role) {
            AppRole.STUDENT -> listOf(
                DashboardStat("Open Jobs", "…", "work", "primary", "jobs"),
                DashboardStat("Upcoming Events", "…", "event", "info", "events"),
                DashboardStat("Placement Drives", "…", "school", "success", "placement/drives"),
                DashboardStat("Unread Messages", "…", "message", "warning", "messages"),
            )
            AppRole.ALUMNI -> listOf(
                DashboardStat("Open Jobs", "…", "work", "primary", "jobs"),
                DashboardStat("Upcoming Events", "…", "event", "info", "events"),
                DashboardStat("Mentorship Requests", "…", "handshake", "success", "mentorship"),
                DashboardStat("Unread Messages", "…", "message", "warning", "messages"),
            )
            AppRole.EMPLOYER -> listOf(
                DashboardStat("Active Postings", "…", "work", "primary", "jobs"),
                DashboardStat("Total Applicants", "…", "people", "info", "jobs"),
                DashboardStat("Upcoming Events", "…", "event", "success", "events"),
                DashboardStat("Unread Messages", "…", "message", "warning", "messages"),
            )
            AppRole.PLACEMENT_OFFICER -> listOf(
                DashboardStat("Active Drives", "…", "school", "primary", "placement/drives"),
                DashboardStat("Companies", "…", "business", "info", "admin/companies"),
                DashboardStat("Placed Students", "…", "people", "success", "admin/outcomes"),
                DashboardStat("Pending Approvals", "…", "notification", "warning", "admin/worklist"),
            )
            AppRole.ADMIN, AppRole.INSTITUTE_ADMIN -> listOf(
                DashboardStat("Total Users", "…", "people", "primary", "admin/users"),
                DashboardStat("Pending Approvals", "…", "apps", "warning", "admin/worklist"),
                DashboardStat("Active Jobs", "…", "work", "info", "jobs"),
                DashboardStat("Upcoming Events", "…", "event", "success", "events"),
                DashboardStat("Reported Issues", "…", "shield", "danger", "admin/support"),
                DashboardStat("Unread Messages", "…", "message", "warning", "messages"),
            )
        }
    }

    private fun quickActionsForRole(role: AppRole): List<DashboardQuickAction> {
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
            AppRole.ADMIN, AppRole.INSTITUTE_ADMIN -> listOf(
                DashboardQuickAction("Approval Worklist", "apps", "admin/worklist"),
                DashboardQuickAction("Manage Users", "people", "admin/users"),
                DashboardQuickAction("Analytics", "dashboard", "admin/analytics"),
            )
        }
    }
}
