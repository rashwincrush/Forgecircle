import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/account_linking_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/auth/user_role.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/directory/directory_list_screen.dart';
import '../../features/directory/profile_detail_screen.dart';
import '../../features/error/error_screen.dart';
import '../../features/admin/admin_worklist_screen.dart';
import '../../features/company/company_list_screen.dart';
import '../../features/contributions/contributions_list_screen.dart';
import '../../features/events/event_detail_screen.dart';
import '../../features/events/events_calendar_screen.dart';
import '../../features/events/events_list_screen.dart';
import '../../features/groups/group_detail_screen.dart';
import '../../features/groups/groups_list_screen.dart';
import '../../features/jobs/job_detail_screen.dart';
import '../../features/jobs/jobs_list_screen.dart';
import '../../features/messaging/messaging_list_screen.dart';
import '../../features/mentorship/mentorship_list_screen.dart';
import '../../features/news/news_list_screen.dart';
import '../../features/notifications/notifications_list_screen.dart';
import '../../features/placement/placement_list_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/own_profile_screen.dart';
import '../../features/settings/biometric_settings_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../auth/user_role_resolver.dart';

/// Provides the app-wide [GoRouter] with auth- and role-based redirect
/// logic.
///
/// Auth redirect:
/// - [AuthLoading] → stay on current route (app shows loading overlay)
/// - [AuthUnauthenticated] → any non-auth route redirects to /login
/// - [AuthAuthenticated] → /login and /signup redirect to the user's
///   role-specific dashboard
///
/// Role redirect:
/// - Authenticated users hitting a role dashboard that doesn't match
///   their resolved role are redirected to their own role dashboard.
///   e.g. an alumni hitting /student → redirected to /alumni.
/// - This prevents cross-role access via manual URL navigation.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authAsync = ref.watch(authStateProvider);

  final authState = authAsync.maybeWhen(
    data: (state) => state,
    orElse: () => const AuthLoading(),
  );

  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isAuthRoute = location == '/login' || location == '/signup';
      final isRoleDashboard = _roleDashboardPaths.contains(location);

      switch (authState) {
        case AuthLoading():
          // Don't redirect while auth state is resolving.
          return null;
        case AuthUnauthenticated():
          return isAuthRoute ? null : '/login';
        case AuthAuthenticated(:final user):
          // Redirect auth routes to the user's role dashboard.
          if (isAuthRoute) {
            return UserRoleResolver.dashboardPathForUser(user);
          }
          // Redirect cross-role dashboard access to the user's own
          // role dashboard.
          if (isRoleDashboard) {
            final userPath = UserRoleResolver.dashboardPathForUser(user);
            if (location != userPath) return userPath;
          }
          return null;
        case AuthError():
          return isAuthRoute ? null : '/login';
        case AuthInitial():
          return null;
      }
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/settings/account-linking',
        builder: (context, state) => const AccountLinkingScreen(),
      ),
      GoRoute(
        path: '/settings/biometric',
        builder: (context, state) => const BiometricSettingsScreen(),
      ),
      // ── Role-specific dashboards ──────────────────────────────────
      GoRoute(
        path: '/alumni',
        builder: (context, state) =>
            const DashboardScreen(role: UserRole.alumni),
      ),
      GoRoute(
        path: '/student',
        builder: (context, state) =>
            const DashboardScreen(role: UserRole.student),
      ),
      GoRoute(
        path: '/placement-officer',
        builder: (context, state) =>
            const DashboardScreen(role: UserRole.placementOfficer),
      ),
      GoRoute(
        path: '/employer',
        builder: (context, state) =>
            const DashboardScreen(role: UserRole.employer),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) =>
            const DashboardScreen(role: UserRole.admin),
      ),
      GoRoute(
        path: '/institute-admin',
        builder: (context, state) =>
            const DashboardScreen(role: UserRole.instituteAdmin),
      ),
      // ── Directory module ────────────────────────────────────────────
      GoRoute(
        path: '/directory',
        builder: (context, state) => const DirectoryListScreen(),
      ),
      GoRoute(
        path: '/directory/:id',
        builder: (context, state) => ProfileDetailScreen(
          profileId: state.pathParameters['id']!,
        ),
      ),
      // ── Jobs module ──────────────────────────────────────────────────
      GoRoute(
        path: '/jobs',
        builder: (context, state) => const JobsListScreen(),
      ),
      GoRoute(
        path: '/jobs/:id',
        builder: (context, state) =>
            JobDetailScreen(jobId: state.pathParameters['id']!),
      ),
      // ── Events module ────────────────────────────────────────────────
      GoRoute(
        path: '/events',
        builder: (context, state) => const EventsListScreen(),
      ),
      GoRoute(
        path: '/events/calendar',
        builder: (context, state) => const EventsCalendarScreen(),
      ),
      GoRoute(
        path: '/events/:id',
        builder: (context, state) =>
            EventDetailScreen(eventId: state.pathParameters['id']!),
      ),
      // ── Groups module ────────────────────────────────────────────────
      GoRoute(
        path: '/groups',
        builder: (context, state) => const GroupsListScreen(),
      ),
      GoRoute(
        path: '/groups/:id',
        builder: (context, state) =>
            GroupDetailScreen(groupId: state.pathParameters['id']!),
      ),
      // ── Profile module ───────────────────────────────────────────────
      GoRoute(
        path: '/profile',
        builder: (context, state) => const OwnProfileScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (context, state) => const EditProfileScreen(),
      ),
      // ── Notifications module ─────────────────────────────────────────
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsListScreen(),
      ),
      // ── Mentorship module ────────────────────────────────────────────
      GoRoute(
        path: '/mentorship',
        builder: (context, state) => const MentorshipListScreen(),
      ),
      // ── Messaging module ─────────────────────────────────────────────
      GoRoute(
        path: '/messaging',
        builder: (context, state) => const MessagingListScreen(),
      ),
      // ── News module ──────────────────────────────────────────────────
      GoRoute(
        path: '/news',
        builder: (context, state) => const NewsListScreen(),
      ),
      // ── Company module ───────────────────────────────────────────────
      GoRoute(
        path: '/companies',
        builder: (context, state) => const CompanyListScreen(),
      ),
      // ── Placement module ─────────────────────────────────────────────
      GoRoute(
        path: '/placement',
        builder: (context, state) => const PlacementListScreen(),
      ),
      // ── Contributions module ─────────────────────────────────────────
      GoRoute(
        path: '/contributions',
        builder: (context, state) => const ContributionsListScreen(),
      ),
      // ── Admin module ─────────────────────────────────────────────────
      GoRoute(
        path: '/admin/worklist',
        builder: (context, state) => const AdminWorklistScreen(),
      ),
    ],
    errorBuilder: (context, state) => const ErrorScreen(),
  );
});

/// The set of role-specific dashboard paths. Used by the redirect
/// logic to detect cross-role access attempts.
const Set<String> _roleDashboardPaths = {
  '/alumni',
  '/student',
  '/placement-officer',
  '/employer',
  '/admin',
  '/super-admin',
};
