package com.forgecircle.core.designsystem.navigation

/**
 * ForgeCircle navigation route constants.
 *
 * Mirrors the `path` values from the web app's `sidebarNav.js`. These are the
 * single source of truth for route strings across feature modules.
 *
 * Note: query-string variants (e.g. `/directory?view=bookmarks`) are represented
 * with a `#`-delimited suffix so they can be used as Compose Navigation routes
 * (which do not allow `?` in the route pattern). Consumers should map the
 * `#view=bookmarks` portion to a query argument or sub-route as needed.
 */
object Routes {
    // Home
    const val DASHBOARD = "/dashboard"
    const val RECENT_ACTIVITY = "/directory#recent"
    const val PRIORITY_ACTIONS = "/jobs/applicants#priority"

    // Alumni Directory
    const val DIRECTORY = "/directory"
    const val DIRECTORY_BOOKMARKS = "/directory#bookmarks"
    const val DIRECTORY_CONNECTIONS = "/directory#connections"

    // Opportunities
    const val JOBS = "/jobs"
    const val APPLICATIONS = "/my-applications"
    const val JOB_ALERTS = "/jobs/alerts"
    const val POST_JOB = "/jobs/post"
    const val MANAGE_POSTINGS = "/jobs/manage"
    const val APPLICANTS = "/jobs/applicants"
    const val OFFERS = "/jobs/offers"
    const val DRAFTS = "/jobs/drafts"

    // Company Profile
    const val COMPANY = "/company"
    const val COMPANY_TEAM = "/company/team"

    // Placement (admin)
    const val ADMIN_COMPANIES = "/admin/companies"
    const val ADMIN_PLACEMENT_DRIVES = "/admin/placement-drives"
    const val ADMIN_OUTCOMES = "/admin/outcomes"
    const val ADMIN_PLACEMENT_REFERRALS = "/admin/placement-referrals"

    // My Placement (student)
    const val PLACEMENT_DRIVES = "/placement/drives"
    const val PLACEMENT_PROFILE = "/placement/profile"
    const val PLACEMENT_STATUS = "/placement/status"

    // Mentorship
    const val MENTORSHIP = "/mentorship"
    const val MENTORSHIP_REQUESTS = "/mentorship#requests"
    const val MENTORSHIP_SESSIONS = "/mentorship#sessions"

    // Events
    const val EVENTS = "/events"
    const val EVENTS_RSVP = "/events#rsvp"
    const val EVENTS_HOSTED = "/events/hosted"

    // Admin Tools (employer)
    const val MESSAGING = "/messages"
    const val NOTIFICATIONS = "/notifications"
    const val BILLING = "/billing"
    const val PROFILE_SETTINGS = "/profile#settings"

    // Communities
    const val GROUPS = "/groups"
    const val NEWS = "/news"

    // Alumni Giving
    const val ALUMNI_GIVING = "/alumni-giving"
    const val ALUMNI_GIVING_CONTRIBUTIONS = "/alumni-giving/my-contributions"
    const val ALUMNI_GIVING_RECURRING = "/alumni-giving/recurring"
    const val ALUMNI_GIVING_LEADERBOARD = "/alumni-giving/leaderboard"

    // Account & Settings
    const val PROFILE = "/profile"
    const val PROFILE_RESUME = "/profile/resume"
    const val PROFILE_SECURITY = "/profile/security"
    const val NOTIFICATION_SETTINGS = "/settings/notifications"
    const val PRIVACY_CENTER = "/privacy-center"
    const val HELP = "/help"
    const val CONTACT = "/contact"

    // Admin Console
    const val ADMIN_WORKLIST = "/admin/worklist"
    const val ADMIN_ANALYTICS = "/admin/analytics"
    const val ADMIN_USERS = "/admin/users"
    const val ADMIN_INVITES = "/admin/invites"
    const val ADMIN_ACTIVITY_LOGS = "/admin/activity-logs"
    const val ADMIN_VERIFY = "/admin/verify"
    const val ADMIN_DATA_TOOLS = "/admin/data-tools"
    const val ADMIN_CSV = "/admin/csv"
    const val ADMIN_MENTOR_APPROVALS = "/admin/mentor-approvals"
    const val ADMIN_GROUPS = "/admin/groups"
    const val ADMIN_NEWS = "/admin/news"
    const val ADMIN_EMAIL_TEMPLATES = "/admin/email-templates"
    const val ADMIN_NOTIFICATIONS = "/admin/notifications"
    const val ADMIN_MESSAGING = "/admin/messaging"
    const val ADMIN_PAYMENTS = "/admin/payments"
    const val ADMIN_CAMPAIGNS = "/admin/campaigns"
    const val ADMIN_ALUMNI_GIVING = "/admin/alumni-giving"
    const val ADMIN_INSIGHTS = "/admin/insights"
    const val ADMIN_SETTINGS = "/admin/settings"
    const val ADMIN_BREACH = "/admin/breach"
    const val ADMIN_SUPPORT = "/admin/support"
    const val ADMIN_FEEDBACK = "/admin/feedback"
    const val ADMIN_SUPER_ADMIN = "/admin/super-admin"
}

/**
 * Sealed hierarchy of all ForgeCircle navigation destinations.
 *
 * Each destination carries its [route] (matching [Routes]), a human-readable
 * [label], and the [testId] from the web sidebar config for parity in tests.
 */
sealed interface NavDestination {
    val route: String
    val label: String
    val testId: String

    // ---------- Home ----------
    data object Dashboard : NavDestination {
        override val route = Routes.DASHBOARD
        override val label = "Dashboard"
        override val testId = "nav-dashboard"
    }

    data object PriorityActions : NavDestination {
        override val route = Routes.PRIORITY_ACTIONS
        override val label = "Review applicants"
        override val testId = "nav-priority-actions"
    }

    data object RecentActivity : NavDestination {
        override val route = Routes.RECENT_ACTIVITY
        override val label = "Recent Activity"
        override val testId = "nav-recent-activity"
    }

    // ---------- Alumni Directory ----------
    data object Directory : NavDestination {
        override val route = Routes.DIRECTORY
        override val label = "People search"
        override val testId = "nav-directory"
    }

    data object DirectoryBookmarks : NavDestination {
        override val route = Routes.DIRECTORY_BOOKMARKS
        override val label = "Bookmarks"
        override val testId = "nav-bookmarks"
    }

    data object DirectoryConnections : NavDestination {
        override val route = Routes.DIRECTORY_CONNECTIONS
        override val label = "Connections"
        override val testId = "nav-connections"
    }

    // ---------- Opportunities ----------
    data object Jobs : NavDestination {
        override val route = Routes.JOBS
        override val label = "Jobs"
        override val testId = "nav-jobs"
    }

    data object Applications : NavDestination {
        override val route = Routes.APPLICATIONS
        override val label = "Applications"
        override val testId = "nav-applications"
    }

    data object JobAlerts : NavDestination {
        override val route = Routes.JOB_ALERTS
        override val label = "Job Alerts"
        override val testId = "nav-job-alerts"
    }

    data object PostJob : NavDestination {
        override val route = Routes.POST_JOB
        override val label = "Post job"
        override val testId = "nav-post-job"
    }

    data object ManagePostings : NavDestination {
        override val route = Routes.MANAGE_POSTINGS
        override val label = "Manage postings"
        override val testId = "nav-manage-postings"
    }

    data object Applicants : NavDestination {
        override val route = Routes.APPLICANTS
        override val label = "Applicants"
        override val testId = "nav-applicants"
    }

    data object Offers : NavDestination {
        override val route = Routes.OFFERS
        override val label = "Offers"
        override val testId = "nav-offers"
    }

    data object Drafts : NavDestination {
        override val route = Routes.DRAFTS
        override val label = "Saved drafts"
        override val testId = "nav-drafts"
    }

    // ---------- Company Profile ----------
    data object CompanyDetails : NavDestination {
        override val route = Routes.COMPANY
        override val label = "Company details"
        override val testId = "nav-company-details"
    }

    data object CompanyTeam : NavDestination {
        override val route = Routes.COMPANY_TEAM
        override val label = "Hiring team"
        override val testId = "nav-company-team"
    }

    // ---------- Placement (admin) ----------
    data object AdminCompanies : NavDestination {
        override val route = Routes.ADMIN_COMPANIES
        override val label = "Companies"
        override val testId = "nav-admin-companies"
    }

    data object AdminPlacementDrives : NavDestination {
        override val route = Routes.ADMIN_PLACEMENT_DRIVES
        override val label = "Drives"
        override val testId = "nav-admin-placement-drives"
    }

    data object AdminOutcomes : NavDestination {
        override val route = Routes.ADMIN_OUTCOMES
        override val label = "Reports"
        override val testId = "nav-admin-outcomes"
    }

    data object AdminPlacementReferrals : NavDestination {
        override val route = Routes.ADMIN_PLACEMENT_REFERRALS
        override val label = "Referrals"
        override val testId = "nav-admin-placement-referrals"
    }

    // ---------- My Placement (student) ----------
    data object PlacementDrives : NavDestination {
        override val route = Routes.PLACEMENT_DRIVES
        override val label = "Browse Drives"
        override val testId = "nav-student-drives"
    }

    data object PlacementProfile : NavDestination {
        override val route = Routes.PLACEMENT_PROFILE
        override val label = "Placement Profile"
        override val testId = "nav-student-placement-profile"
    }

    data object PlacementStatus : NavDestination {
        override val route = Routes.PLACEMENT_STATUS
        override val label = "Application Status"
        override val testId = "nav-student-placement-status"
    }

    // ---------- Mentorship ----------
    data object Mentorship : NavDestination {
        override val route = Routes.MENTORSHIP
        override val label = "Find mentor"
        override val testId = "nav-mentorship"
    }

    data object MentorshipRequests : NavDestination {
        override val route = Routes.MENTORSHIP_REQUESTS
        override val label = "Requests"
        override val testId = "nav-mentorship-requests"
    }

    data object MentorshipSessions : NavDestination {
        override val route = Routes.MENTORSHIP_SESSIONS
        override val label = "Sessions"
        override val testId = "nav-mentorship-sessions"
    }

    // ---------- Events ----------
    data object Events : NavDestination {
        override val route = Routes.EVENTS
        override val label = "Discover"
        override val testId = "nav-events"
    }

    data object EventsRsvp : NavDestination {
        override val route = Routes.EVENTS_RSVP
        override val label = "RSVP"
        override val testId = "nav-events-rsvp"
    }

    data object EventsHosted : NavDestination {
        override val route = Routes.EVENTS_HOSTED
        override val label = "My events"
        override val testId = "nav-events-hosted"
    }

    // ---------- Messaging / Notifications / Billing ----------
    data object Messages : NavDestination {
        override val route = Routes.MESSAGING
        override val label = "Messages"
        override val testId = "nav-employer-messages-standalone"
    }

    data object Notifications : NavDestination {
        override val route = Routes.NOTIFICATIONS
        override val label = "Notifications"
        override val testId = "nav-notifications"
    }

    data object Billing : NavDestination {
        override val route = Routes.BILLING
        override val label = "Billing"
        override val testId = "nav-employer-billing"
    }

    // ---------- Communities ----------
    data object Groups : NavDestination {
        override val route = Routes.GROUPS
        override val label = "Groups"
        override val testId = "nav-groups"
    }

    data object News : NavDestination {
        override val route = Routes.NEWS
        override val label = "News"
        override val testId = "nav-news"
    }

    // ---------- Alumni Giving ----------
    data object AlumniGiving : NavDestination {
        override val route = Routes.ALUMNI_GIVING
        override val label = "Browse"
        override val testId = "nav-alumni-giving"
    }

    data object AlumniGivingContributions : NavDestination {
        override val route = Routes.ALUMNI_GIVING_CONTRIBUTIONS
        override val label = "My Contributions"
        override val testId = "nav-alumni-giving-contributions"
    }

    data object AlumniGivingRecurring : NavDestination {
        override val route = Routes.ALUMNI_GIVING_RECURRING
        override val label = "Recurring"
        override val testId = "nav-alumni-giving-recurring"
    }

    data object AlumniGivingLeaderboard : NavDestination {
        override val route = Routes.ALUMNI_GIVING_LEADERBOARD
        override val label = "Leaderboard"
        override val testId = "nav-alumni-giving-leaderboard"
    }

    // ---------- Account & Settings ----------
    data object Profile : NavDestination {
        override val route = Routes.PROFILE
        override val label = "My Profile"
        override val testId = "nav-profile"
    }

    data object ProfileResume : NavDestination {
        override val route = Routes.PROFILE_RESUME
        override val label = "Resume & Job Prefs"
        override val testId = "nav-profile-resume"
    }

    data object ProfileSecurity : NavDestination {
        override val route = Routes.PROFILE_SECURITY
        override val label = "Security & Privacy"
        override val testId = "nav-profile-security"
    }

    data object NotificationSettings : NavDestination {
        override val route = Routes.NOTIFICATION_SETTINGS
        override val label = "Notification Settings"
        override val testId = "nav-notification-settings"
    }

    data object PrivacyCenter : NavDestination {
        override val route = Routes.PRIVACY_CENTER
        override val label = "Privacy Center"
        override val testId = "nav-privacy-center"
    }

    data object Help : NavDestination {
        override val route = Routes.HELP
        override val label = "Help Center"
        override val testId = "nav-help"
    }

    data object Contact : NavDestination {
        override val route = Routes.CONTACT
        override val label = "Contact Us"
        override val testId = "nav-contact"
    }

    // ---------- Admin Console ----------
    data object AdminWorklist : NavDestination {
        override val route = Routes.ADMIN_WORKLIST
        override val label = "Worklist"
        override val testId = "nav-admin-worklist"
    }

    data object AdminAnalytics : NavDestination {
        override val route = Routes.ADMIN_ANALYTICS
        override val label = "Analytics"
        override val testId = "nav-admin-analytics"
    }

    data object AdminUsers : NavDestination {
        override val route = Routes.ADMIN_USERS
        override val label = "Users"
        override val testId = "nav-admin-users"
    }

    data object AdminInvites : NavDestination {
        override val route = Routes.ADMIN_INVITES
        override val label = "Invite Users"
        override val testId = "nav-admin-invites"
    }

    data object AdminActivityLogs : NavDestination {
        override val route = Routes.ADMIN_ACTIVITY_LOGS
        override val label = "Activity Logs"
        override val testId = "nav-admin-activity-logs"
    }

    data object AdminVerify : NavDestination {
        override val route = Routes.ADMIN_VERIFY
        override val label = "Data Verification"
        override val testId = "nav-admin-verify"
    }

    data object AdminDataTools : NavDestination {
        override val route = Routes.ADMIN_DATA_TOOLS
        override val label = "Data Tools"
        override val testId = "nav-admin-data-tools"
    }

    data object AdminCsv : NavDestination {
        override val route = Routes.ADMIN_CSV
        override val label = "CSV Import/Export"
        override val testId = "nav-admin-csv"
    }

    data object AdminMentorApprovals : NavDestination {
        override val route = Routes.ADMIN_MENTOR_APPROVALS
        override val label = "Mentor Approvals"
        override val testId = "nav-admin-mentor-approvals"
    }

    data object AdminGroups : NavDestination {
        override val route = Routes.ADMIN_GROUPS
        override val label = "Groups"
        override val testId = "nav-admin-groups"
    }

    data object AdminNews : NavDestination {
        override val route = Routes.ADMIN_NEWS
        override val label = "News"
        override val testId = "nav-admin-news"
    }

    data object AdminEmailTemplates : NavDestination {
        override val route = Routes.ADMIN_EMAIL_TEMPLATES
        override val label = "Email Templates"
        override val testId = "nav-admin-email-templates"
    }

    data object AdminNotifications : NavDestination {
        override val route = Routes.ADMIN_NOTIFICATIONS
        override val label = "Notification Analytics"
        override val testId = "nav-admin-notifications"
    }

    data object AdminMessaging : NavDestination {
        override val route = Routes.ADMIN_MESSAGING
        override val label = "Messaging"
        override val testId = "nav-admin-messaging"
    }

    data object AdminPayments : NavDestination {
        override val route = Routes.ADMIN_PAYMENTS
        override val label = "Payments"
        override val testId = "nav-admin-payments"
    }

    data object AdminCampaigns : NavDestination {
        override val route = Routes.ADMIN_CAMPAIGNS
        override val label = "Campaigns"
        override val testId = "nav-admin-campaigns"
    }

    data object AdminAlumniGiving : NavDestination {
        override val route = Routes.ADMIN_ALUMNI_GIVING
        override val label = "Giving"
        override val testId = "nav-admin-alumni-giving"
    }

    data object AdminInsights : NavDestination {
        override val route = Routes.ADMIN_INSIGHTS
        override val label = "Insights"
        override val testId = "nav-admin-insights"
    }

    data object AdminSettings : NavDestination {
        override val route = Routes.ADMIN_SETTINGS
        override val label = "Settings"
        override val testId = "nav-admin-settings"
    }

    data object AdminBreach : NavDestination {
        override val route = Routes.ADMIN_BREACH
        override val label = "Breach Report"
        override val testId = "nav-admin-breach"
    }

    data object AdminSupport : NavDestination {
        override val route = Routes.ADMIN_SUPPORT
        override val label = "Bugs & Issues"
        override val testId = "nav-admin-support"
    }

    data object AdminFeedback : NavDestination {
        override val route = Routes.ADMIN_FEEDBACK
        override val label = "Feedback Reports"
        override val testId = "nav-admin-feedback"
    }

    data object AdminSuperAdmin : NavDestination {
        override val route = Routes.ADMIN_SUPER_ADMIN
        override val label = "Super Admin"
        override val testId = "nav-admin-super-admin"
    }
}
