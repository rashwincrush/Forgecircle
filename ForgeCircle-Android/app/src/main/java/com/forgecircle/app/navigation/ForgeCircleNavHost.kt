package com.forgecircle.app.navigation

import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.forgecircle.core.auth.AuthState
import com.forgecircle.core.designsystem.components.ForgeCircleScaffold
import com.forgecircle.feature.auth.*
import com.forgecircle.feature.admin.AdminScreen
import com.forgecircle.feature.alumnigiving.AlumniGivingScreen
import com.forgecircle.feature.company.CompanyScreen
import com.forgecircle.feature.dashboard.DashboardScreen
import com.forgecircle.feature.directory.DirectoryScreen
import com.forgecircle.feature.events.EventsScreen
import com.forgecircle.feature.groups.GroupsScreen
import com.forgecircle.feature.jobs.JobsScreen
import com.forgecircle.feature.mentorship.MentorshipScreen
import com.forgecircle.feature.messages.MessagesScreen
import com.forgecircle.feature.news.NewsScreen
import com.forgecircle.feature.notifications.NotificationsScreen
import com.forgecircle.feature.placement.PlacementScreen
import com.forgecircle.feature.profile.ProfileScreen

object Routes {
    // Auth
    const val LANDING = "landing"
    const val LOGIN = "login"
    const val REGISTER = "register"
    const val FORGOT_PASSWORD = "forgot_password"
    const val VERIFY_EMAIL = "verify_email"
    const val ONBOARDING = "onboarding"
    const val APPROVAL_PENDING = "approval_pending"
    const val REJECTION = "rejection"
    const val UPDATE_PASSWORD = "update_password"
    const val OAUTH_CALLBACK = "oauth_callback"

    // Main
    const val DASHBOARD = "dashboard"
    const val DIRECTORY = "directory"
    const val DIRECTORY_DETAIL = "directory/{userId}"
    const val JOBS = "jobs"
    const val JOB_DETAIL = "jobs/{jobId}"
    const val JOB_POST = "jobs/post"
    const val MY_APPLICATIONS = "my_applications"
    const val JOB_ALERTS = "jobs/alerts"
    const val MENTORSHIP = "mentorship"
    const val EVENTS = "events"
    const val EVENT_DETAIL = "events/{eventId}"
    const val GROUPS = "groups"
    const val GROUP_DETAIL = "groups/{groupId}"
    const val MESSAGES = "messages"
    const val NEWS = "news"
    const val NEWS_DETAIL = "news/{slug}"
    const val NOTIFICATIONS = "notifications"
    const val NOTIFICATION_SETTINGS = "notification_settings"
    const val ALUMNI_GIVING = "alumni_giving"
    const val ALUMNI_GIVING_DETAIL = "alumni_giving/{itemId}"
    const val ALUMNI_GIVING_CONTRIBUTIONS = "alumni_giving/contributions"
    const val ALUMNI_GIVING_LEADERBOARD = "alumni_giving/leaderboard"
    const val PROFILE = "profile"
    const val PROFILE_DETAIL = "profile/{userId}"
    const val PROFILE_SECURITY = "profile/security"
    const val PROFILE_RESUME = "profile/resume"
    const val PRIVACY_CENTER = "privacy_center"
    const val HELP = "help"
    const val CONTACT = "contact"
    const val COMPANY = "company"
    const val COMPANY_EDIT = "company/edit"
    const val COMPANY_DETAIL = "companies/{companyId}"

    // Placement
    const val PLACEMENT_DRIVES = "placement/drives"
    const val PLACEMENT_PROFILE = "placement/profile"
    const val PLACEMENT_STATUS = "placement/status"
    const val ADMIN_COMPANIES = "admin/companies"
    const val ADMIN_DRIVES = "admin/placement-drives"
    const val ADMIN_DRIVE_DETAIL = "admin/placement-drives/{driveId}"
    const val ADMIN_OUTCOMES = "admin/outcomes"

    // Admin
    const val ADMIN_WORKLIST = "admin/worklist"
    const val ADMIN_USERS = "admin/users"
    const val ADMIN_ANALYTICS = "admin/analytics"
    const val ADMIN_SETTINGS = "admin/settings"
    const val ADMIN_INVITES = "admin/invites"
    const val ADMIN_ACTIVITY_LOGS = "admin/activity-logs"
    const val ADMIN_GROUPS = "admin/groups"
    const val ADMIN_NEWS = "admin/news"
    const val ADMIN_EMAIL_TEMPLATES = "admin/email-templates"
    const val ADMIN_PAYMENTS = "admin/payments"
    const val ADMIN_CAMPAIGNS = "admin/campaigns"
    const val ADMIN_MESSAGING = "admin/messaging"
    const val ADMIN_BREACH = "admin/breach"
    const val ADMIN_SUPPORT = "admin/support"

    // Pricing
    const val PRICING = "pricing"
    const val PLAN_UPGRADE = "plan_upgrade"

    fun directoryDetail(userId: String) = "directory/$userId"
    fun jobDetail(jobId: String) = "jobs/$jobId"
    fun eventDetail(eventId: String) = "events/$eventId"
    fun groupDetail(groupId: String) = "groups/$groupId"
    fun newsDetail(slug: String) = "news/$slug"
    fun alumniGivingDetail(itemId: String) = "alumni_giving/$itemId"
    fun profileDetail(userId: String) = "profile/$userId"
    fun companyDetail(companyId: String) = "companies/$companyId"
    fun adminDriveDetail(driveId: String) = "admin/placement-drives/$driveId"
}

@Composable
fun ForgeCircleNavHost(
    authState: AuthState,
    onLogout: () -> Unit,
) {
    val navController = rememberNavController()

    when (authState) {
        is AuthState.Loading -> {
            // Splash screen handles this
        }

        is AuthState.Unauthenticated -> {
            NavHost(
                navController = navController,
                startDestination = Routes.LANDING,
            ) {
                composable(Routes.LANDING) {
                    LandingScreen(
                        onNavigateToLogin = { navController.navigate(Routes.LOGIN) },
                        onNavigateToRegister = { navController.navigate(Routes.REGISTER) },
                    )
                }
                composable(Routes.LOGIN) {
                    LoginScreen(
                        onNavigateToRegister = { navController.navigate(Routes.REGISTER) },
                        onNavigateToForgotPassword = { navController.navigate(Routes.FORGOT_PASSWORD) },
                    )
                }
                composable(Routes.REGISTER) {
                    RegisterScreen(
                        onNavigateToLogin = { navController.navigate(Routes.LOGIN) },
                    )
                }
                composable(Routes.FORGOT_PASSWORD) {
                    ForgotPasswordScreen(
                        onNavigateToLogin = { navController.navigateUp() },
                    )
                }
                composable(Routes.VERIFY_EMAIL) {
                    VerifyEmailScreen(
                        onNavigateToLogin = { navController.navigateUp() },
                    )
                }
                composable(Routes.OAUTH_CALLBACK) {
                    OAuthCallbackScreen()
                }
                composable(Routes.PRICING) {
                    Text("Pricing")
                }
                composable(Routes.HELP) {
                    Text("Help Center")
                }
                composable(Routes.CONTACT) {
                    Text("Contact Us")
                }
                composable(Routes.PRIVACY_CENTER) {
                    Text("Privacy Center")
                }
            }
        }

        is AuthState.PendingApproval -> {
            NavHost(
                navController = navController,
                startDestination = Routes.APPROVAL_PENDING,
            ) {
                composable(Routes.APPROVAL_PENDING) {
                    ApprovalPendingScreen(
                        email = authState.email,
                        onSignOut = onLogout,
                    )
                }
            }
        }

        is AuthState.Rejected -> {
            NavHost(
                navController = navController,
                startDestination = Routes.REJECTION,
            ) {
                composable(Routes.REJECTION) {
                    RejectionScreen(
                        reason = authState.reason,
                        onSignOut = onLogout,
                    )
                }
            }
        }

        is AuthState.NeedsOnboarding -> {
            NavHost(
                navController = navController,
                startDestination = Routes.ONBOARDING,
            ) {
                composable(Routes.ONBOARDING) {
                    OnboardingScreen(
                        userId = authState.userId,
                        onComplete = onLogout,
                    )
                }
            }
        }

        is AuthState.Authenticated -> {
            ForgeCircleScaffold(
                navController = navController,
                authState = authState,
                onLogout = onLogout,
            ) { innerPadding ->
                NavHost(
                    modifier = Modifier.padding(innerPadding),
                    navController = navController,
                    startDestination = Routes.DASHBOARD,
                ) {
                    // Dashboard
                    composable(Routes.DASHBOARD) {
                        DashboardScreen(
                            userId = authState.userId,
                            role = authState.role,
                        )
                    }

                    // Directory
                    composable(Routes.DIRECTORY) {
                        DirectoryScreen()
                    }
                    composable(
                        route = Routes.DIRECTORY_DETAIL,
                        arguments = listOf(navArgument("userId") { type = NavType.StringType }),
                    ) {
                        // feature:directory detail
                    }

                    // Jobs
                    composable(Routes.JOBS) {
                        JobsScreen()
                    }
                    composable(
                        route = Routes.JOB_DETAIL,
                        arguments = listOf(navArgument("jobId") { type = NavType.StringType }),
                    ) {
                        // feature:jobs detail
                    }
                    composable(Routes.JOB_POST) {
                        // feature:jobs post
                    }
                    composable(Routes.MY_APPLICATIONS) {
                        // feature:jobs applications
                    }
                    composable(Routes.JOB_ALERTS) {
                        // feature:jobs alerts
                    }

                    // Mentorship
                    composable(Routes.MENTORSHIP) {
                        MentorshipScreen()
                    }

                    // Events
                    composable(Routes.EVENTS) {
                        EventsScreen()
                    }
                    composable(
                        route = Routes.EVENT_DETAIL,
                        arguments = listOf(navArgument("eventId") { type = NavType.StringType }),
                    ) {
                        // feature:events detail
                    }

                    // Groups
                    composable(Routes.GROUPS) {
                        GroupsScreen()
                    }
                    composable(
                        route = Routes.GROUP_DETAIL,
                        arguments = listOf(navArgument("groupId") { type = NavType.StringType }),
                    ) {
                        // feature:groups detail
                    }

                    // Messages
                    composable(Routes.MESSAGES) {
                        MessagesScreen()
                    }

                    // News
                    composable(Routes.NEWS) {
                        NewsScreen()
                    }
                    composable(
                        route = Routes.NEWS_DETAIL,
                        arguments = listOf(navArgument("slug") { type = NavType.StringType }),
                    ) {
                        NewsScreen()
                    }

                    // Notifications
                    composable(Routes.NOTIFICATIONS) {
                        NotificationsScreen()
                    }
                    composable(Routes.NOTIFICATION_SETTINGS) {
                        NotificationsScreen()
                    }

                    // Alumni Giving
                    composable(Routes.ALUMNI_GIVING) {
                        AlumniGivingScreen()
                    }
                    composable(
                        route = Routes.ALUMNI_GIVING_DETAIL,
                        arguments = listOf(navArgument("itemId") { type = NavType.StringType }),
                    ) {
                        AlumniGivingScreen()
                    }
                    composable(Routes.ALUMNI_GIVING_CONTRIBUTIONS) {
                        AlumniGivingScreen()
                    }
                    composable(Routes.ALUMNI_GIVING_LEADERBOARD) {
                        AlumniGivingScreen()
                    }

                    // Profile
                    composable(Routes.PROFILE) {
                        ProfileScreen()
                    }
                    composable(
                        route = Routes.PROFILE_DETAIL,
                        arguments = listOf(navArgument("userId") { type = NavType.StringType }),
                    ) {
                        // feature:profile detail
                    }
                    composable(Routes.PROFILE_SECURITY) {
                        // feature:profile security
                    }
                    composable(Routes.PROFILE_RESUME) {
                        // feature:profile resume
                    }

                    // Company
                    composable(Routes.COMPANY) {
                        CompanyScreen()
                    }
                    composable(Routes.COMPANY_EDIT) {
                        CompanyScreen()
                    }
                    composable(
                        route = Routes.COMPANY_DETAIL,
                        arguments = listOf(navArgument("companyId") { type = NavType.StringType }),
                    ) {
                        CompanyScreen()
                    }

                    // Placement (student)
                    composable(Routes.PLACEMENT_DRIVES) {
                        PlacementScreen()
                    }
                    composable(Routes.PLACEMENT_PROFILE) {
                        PlacementScreen()
                    }
                    composable(Routes.PLACEMENT_STATUS) {
                        PlacementScreen()
                    }

                    // Placement (admin)
                    composable(Routes.ADMIN_COMPANIES) {
                        CompanyScreen()
                    }
                    composable(Routes.ADMIN_DRIVES) {
                        PlacementScreen()
                    }
                    composable(
                        route = Routes.ADMIN_DRIVE_DETAIL,
                        arguments = listOf(navArgument("driveId") { type = NavType.StringType }),
                    ) {
                        PlacementScreen()
                    }
                    composable(Routes.ADMIN_OUTCOMES) {
                        PlacementScreen()
                    }

                    // Admin Console
                    composable(Routes.ADMIN_WORKLIST) {
                        AdminScreen()
                    }
                    composable(Routes.ADMIN_USERS) {
                        AdminScreen()
                    }
                    composable(Routes.ADMIN_ANALYTICS) {
                        // feature:admin analytics
                    }
                    composable(Routes.ADMIN_SETTINGS) {
                        // feature:admin settings
                    }
                    composable(Routes.ADMIN_INVITES) {
                        // feature:admin invites
                    }
                    composable(Routes.ADMIN_ACTIVITY_LOGS) {
                        // feature:admin activity logs
                    }
                    composable(Routes.ADMIN_GROUPS) {
                        // feature:admin groups
                    }
                    composable(Routes.ADMIN_NEWS) {
                        // feature:admin news
                    }
                    composable(Routes.ADMIN_EMAIL_TEMPLATES) {
                        // feature:admin email templates
                    }
                    composable(Routes.ADMIN_PAYMENTS) {
                        // feature:admin payments
                    }
                    composable(Routes.ADMIN_CAMPAIGNS) {
                        // feature:admin campaigns
                    }
                    composable(Routes.ADMIN_MESSAGING) {
                        // feature:admin messaging
                    }
                    composable(Routes.ADMIN_BREACH) {
                        // feature:admin breach
                    }
                    composable(Routes.ADMIN_SUPPORT) {
                        // feature:admin support
                    }

                    // Pricing
                    composable(Routes.PRICING) {
                        // feature:auth pricing
                    }
                    composable(Routes.PLAN_UPGRADE) {
                        // feature:auth plan upgrade
                    }
                }
            }
        }
    }
}
