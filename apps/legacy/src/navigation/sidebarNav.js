/**
 * sidebarNav.js — Centralized sidebar navigation config for ForgeCircle.
 *
 * Single source of truth for the role-aware, permission-driven, collapsible
 * left sidebar. Extracted from Navigation.js so the config and the filtering
 * logic can be unit-tested independently of React rendering.
 *
 * Conventions:
 * - Each group has: id, label, icon, items[], optional adminOnly/placementOnly flags.
 * - Each item has: path, label, icon, permission, testId, flag (feature flag key or null).
 * - Optional item flags: adminOnly, superAdminOnly, placementOnly, employerOnly.
 * - Icons are Heroicons components (kept as references; consumers render them).
 * - Routes MUST already exist in App.js. Do not invent routes here.
 *
 * Security note: This config is UX only. Route guards (ProtectedRoute, AdminGate,
 * FeatureGate) and RLS remain the source of truth for authorization. Hiding a nav
 * item here does NOT block the route.
 */

import {
  HomeIcon,
  UsersIcon,
  CalendarIcon,
  BriefcaseIcon,
  BookmarkIcon,
  AcademicCapIcon,
  ChatBubbleLeftRightIcon,
  CogIcon,
  UserGroupIcon,
  ShieldCheckIcon,
  ClipboardDocumentCheckIcon,
  ChartBarIcon,
  DocumentCheckIcon,
  HeartIcon,
  TicketIcon,
  RocketLaunchIcon,
  BuildingOffice2Icon,
  UserPlusIcon,
  PlusIcon,
  BellIcon,
  UserCircleIcon,
  LifebuoyIcon,
  LockClosedIcon,
  DocumentTextIcon,
  EnvelopeIcon,
  CurrencyDollarIcon,
  MegaphoneIcon,
  ExclamationTriangleIcon,
  KeyIcon,
  SparklesIcon,
  CubeIcon,
  NewspaperIcon,
  CheckBadgeIcon,
  AdjustmentsHorizontalIcon,
} from '@heroicons/react/24/outline';

export const SIDEBAR_COLLAPSE_KEY = 'forgecircle_sidebar_collapsed';

/**
 * @typedef {Object} NavItem
 * @property {string} path
 * @property {string} label
 * @property {React.ComponentType<{ className?: string }>} icon
 * @property {string} permission
 * @property {string} testId
 * @property {string|null} flag
 * @property {boolean} [adminOnly]
 * @property {boolean} [superAdminOnly]
 * @property {boolean} [placementOnly]
 * @property {boolean} [employerOnly]
 */

/**
 * @typedef {Object} NavGroup
 * @property {string} id
 * @property {string} label
 * @property {React.ComponentType<{ className?: string }>} icon
 * @property {NavItem[]} items
 * @property {boolean} [adminOnly]
 * @property {boolean} [placementOnly]
 * @property {boolean} [employerOnly]
 */

/** @type {NavGroup[]} */
export const NAV_GROUPS = [
  {
    id: 'home',
    label: 'Home',
    icon: HomeIcon,
    items: [
      { path: '/dashboard', label: 'Dashboard', icon: HomeIcon, permission: 'access:dashboard', testId: 'nav-dashboard', flag: null },
      // Employer-specific: Priority actions (quick access to pending items)
      { path: '/jobs/applicants', label: 'Review applicants', icon: ExclamationTriangleIcon, permission: 'view:job_applications', testId: 'nav-priority-actions', flag: null, employerOnly: true },
      { path: '/directory', label: 'Recent Activity', icon: ChartBarIcon, permission: 'access:dashboard', testId: 'nav-recent-activity', flag: null, employerHidden: true },
    ],
  },
  {
    id: 'directory',
    label: 'Alumni Directory',
    icon: UsersIcon,
    employerHidden: true,
    items: [
      { path: '/directory', label: 'People search', icon: UsersIcon, permission: 'view:alumni_directory', testId: 'nav-directory', flag: 'directory_enabled' },
      { path: '/directory?view=bookmarks', label: 'Bookmarks', icon: BookmarkIcon, permission: 'view:alumni_directory', testId: 'nav-bookmarks', flag: 'directory_enabled' },
      { path: '/directory?view=connections', label: 'Connections', icon: UserGroupIcon, permission: 'view:alumni_directory', testId: 'nav-connections', flag: 'directory_enabled' },
    ],
  },
  {
    id: 'opportunities',
    label: 'Opportunities',
    icon: BriefcaseIcon,
    items: [
      { path: '/jobs', label: 'Jobs', icon: BriefcaseIcon, permission: 'view:jobs', testId: 'nav-jobs', flag: 'jobs_enabled', employerHidden: true },
      { path: '/my-applications', label: 'Applications', icon: DocumentCheckIcon, permission: 'view:jobs', testId: 'nav-applications', flag: 'jobs_enabled', employerHidden: true },
      { path: '/jobs/alerts', label: 'Job Alerts', icon: BellIcon, permission: 'view:jobs', testId: 'nav-job-alerts', flag: 'jobs_enabled', employerHidden: true },
      { path: '/jobs/post', label: 'Post job', icon: PlusIcon, permission: 'post:jobs', testId: 'nav-post-job', flag: 'jobs_enabled' },
      // Employer-specific items (only visible to employer role)
      // Manage postings: visible to anyone with post:jobs (employer + alumni + admin)
      { path: '/jobs/manage', label: 'Manage postings', icon: ClipboardDocumentCheckIcon, permission: 'post:jobs', testId: 'nav-manage-postings', flag: 'jobs_enabled' },
      { path: '/jobs/applicants', label: 'Applicants', icon: UsersIcon, permission: 'manage:jobs', testId: 'nav-applicants', flag: 'jobs_enabled', employerOnly: true },
      { path: '/jobs/offers', label: 'Offers', icon: DocumentCheckIcon, permission: 'manage:jobs', testId: 'nav-offers', flag: 'jobs_enabled', employerOnly: true },
      { path: '/jobs/drafts', label: 'Saved drafts', icon: DocumentTextIcon, permission: 'post:jobs', testId: 'nav-drafts', flag: 'jobs_enabled', employerOnly: true },
    ],
  },
  {
    id: 'employer-company',
    label: 'Company Profile',
    icon: BuildingOffice2Icon,
    employerOnly: true,
    items: [
      { path: '/company', label: 'Company details', icon: BuildingOffice2Icon, permission: 'manage:company_profile', testId: 'nav-company-details', flag: null, employerOnly: true },
      { path: '/company/team', label: 'Hiring team', icon: UserGroupIcon, permission: 'manage:company_profile', testId: 'nav-company-team', flag: null, employerOnly: true },
    ],
  },
  {
    id: 'placement',
    label: 'Placement',
    icon: BuildingOffice2Icon,
    placementOnly: true,
    employerHidden: true,
    items: [
      { path: '/admin/companies', label: 'Companies', icon: BuildingOffice2Icon, permission: 'manage:company_crm', testId: 'nav-admin-companies', flag: 'placements_enabled', placementOnly: true },
      { path: '/admin/placement-drives', label: 'Drives', icon: RocketLaunchIcon, permission: 'manage:placement_drives', testId: 'nav-admin-placement-drives', flag: 'placements_enabled', placementOnly: true },
      { path: '/admin/outcomes', label: 'Reports', icon: ChartBarIcon, permission: 'view:placement_reports', testId: 'nav-admin-outcomes', flag: 'placements_enabled', placementOnly: true },
      { path: '/admin/placement-referrals', label: 'Referrals', icon: UserPlusIcon, permission: 'manage:placement_drives', testId: 'nav-admin-placement-referrals', flag: 'placements_enabled', placementOnly: true },
    ],
  },
  {
    id: 'student-placement',
    label: 'My Placement',
    icon: AcademicCapIcon,
    employerHidden: true,
    items: [
      { path: '/placement/drives', label: 'Browse Drives', icon: RocketLaunchIcon, permission: 'access:profile_settings', testId: 'nav-student-drives', flag: 'placements_enabled' },
      { path: '/placement/profile', label: 'Placement Profile', icon: UserCircleIcon, permission: 'access:profile_settings', testId: 'nav-student-placement-profile', flag: 'placements_enabled' },
      { path: '/placement/status', label: 'Application Status', icon: DocumentCheckIcon, permission: 'access:profile_settings', testId: 'nav-student-placement-status', flag: 'placements_enabled' },
    ],
  },
  {
    id: 'mentorship',
    label: 'Mentorship',
    icon: AcademicCapIcon,
    employerHidden: true,
    items: [
      { path: '/mentorship', label: 'Find mentor', icon: AcademicCapIcon, permission: 'request:mentorship', testId: 'nav-mentorship', flag: 'mentorship_enabled' },
      { path: '/mentorship?view=requests', label: 'Requests', icon: ClipboardDocumentCheckIcon, permission: 'request:mentorship', testId: 'nav-mentorship-requests', flag: 'mentorship_enabled' },
      { path: '/mentorship?view=sessions', label: 'Sessions', icon: CalendarIcon, permission: 'request:mentorship', testId: 'nav-mentorship-sessions', flag: 'mentorship_enabled' },
    ],
  },
  {
    id: 'events',
    label: 'Events',
    icon: CalendarIcon,
    items: [
      { path: '/events', label: 'Discover', icon: CalendarIcon, permission: 'access:events', testId: 'nav-events', flag: 'events_enabled' },
      { path: '/events?view=rsvp', label: 'RSVP', icon: DocumentCheckIcon, permission: 'access:events', testId: 'nav-events-rsvp', flag: 'events_enabled' },
      { path: '/events/hosted', label: 'My events', icon: RocketLaunchIcon, permission: 'access:events', testId: 'nav-events-hosted', flag: 'events_enabled', employerOnly: true },
    ],
  },
  {
    // Employer-specific Admin Tools group — removed; Messaging is now standalone
    id: 'employer-admin-tools',
    label: 'Admin Tools',
    icon: CogIcon,
    employerOnly: true,
    employerHidden: true, // Removed per employer sidebar redesign; Messaging is standalone
    items: [
      { path: '/messages', label: 'Messaging', icon: ChatBubbleLeftRightIcon, permission: 'message:users', testId: 'nav-employer-messages', flag: 'messaging_enabled', employerOnly: true },
      { path: '/notifications', label: 'Notifications', icon: BellIcon, permission: 'access:profile_settings', testId: 'nav-employer-notifications', flag: 'notifications_enabled', employerOnly: true },
      { path: '/billing', label: 'Billing', icon: CurrencyDollarIcon, permission: 'access:profile_settings', testId: 'nav-employer-billing', flag: null, employerOnly: true },
      { path: '/profile', label: 'Profile settings', icon: UserCircleIcon, permission: 'access:profile_settings', testId: 'nav-employer-profile-settings', flag: null, employerOnly: true },
    ],
  },
  {
    // Employer standalone Messaging module (leaf — single item, direct navigate)
    id: 'employer-messaging',
    label: 'Messaging',
    icon: ChatBubbleLeftRightIcon,
    employerOnly: true,
    items: [
      { path: '/messages', label: 'Messages', icon: ChatBubbleLeftRightIcon, permission: 'message:users', testId: 'nav-employer-messages-standalone', flag: 'messaging_enabled', employerOnly: true },
    ],
  },
  {
    id: 'communities',
    label: 'Communities',
    icon: UserGroupIcon,
    items: [
      { path: '/groups', label: 'Groups', icon: UserGroupIcon, permission: 'access:groups', testId: 'nav-groups', flag: 'groups_enabled', employerHidden: true },
      { path: '/news', label: 'News', icon: BookmarkIcon, permission: 'access:news', testId: 'nav-news', flag: 'news_enabled' },
      { path: '/messages', label: 'Messages', icon: ChatBubbleLeftRightIcon, permission: 'message:users', testId: 'nav-messages', flag: 'messaging_enabled', employerHidden: true },
    ],
  },
  {
    id: 'alumni-giving',
    label: 'Alumni Giving',
    icon: HeartIcon,
    employerHidden: true,
    items: [
      { path: '/alumni-giving', label: 'Browse', icon: HeartIcon, permission: 'access:profile_settings', testId: 'nav-alumni-giving', flag: 'alumni_giving_enabled' },
      { path: '/alumni-giving/my-contributions', label: 'My Contributions', icon: CurrencyDollarIcon, permission: 'access:profile_settings', testId: 'nav-alumni-giving-contributions', flag: 'alumni_giving_enabled' },
      { path: '/alumni-giving/recurring', label: 'Recurring', icon: ClipboardDocumentCheckIcon, permission: 'access:profile_settings', testId: 'nav-alumni-giving-recurring', flag: 'alumni_giving_enabled' },
      { path: '/alumni-giving/leaderboard', label: 'Leaderboard', icon: ChartBarIcon, permission: 'access:profile_settings', testId: 'nav-alumni-giving-leaderboard', flag: 'alumni_giving_enabled' },
    ],
  },
  {
    id: 'account',
    label: 'Account & Settings',
    icon: UserCircleIcon,
    employerHidden: true,
    items: [
      { path: '/profile', label: 'My Profile', icon: UserCircleIcon, permission: 'access:profile_settings', testId: 'nav-profile', flag: null },
      { path: '/profile/resume', label: 'Resume & Job Prefs', icon: DocumentTextIcon, permission: 'access:profile_settings', testId: 'nav-profile-resume', flag: null, employerHidden: true },
      { path: '/profile/security', label: 'Security & Privacy', icon: ShieldCheckIcon, permission: 'access:profile_settings', testId: 'nav-profile-security', flag: null },
      { path: '/notifications', label: 'Notifications', icon: BellIcon, permission: 'access:profile_settings', testId: 'nav-notifications', flag: 'notifications_enabled' },
      { path: '/settings/notifications', label: 'Notification Settings', icon: CogIcon, permission: 'access:profile_settings', testId: 'nav-notification-settings', flag: 'notifications_enabled' },
      { path: '/privacy-center', label: 'Privacy Center', icon: LockClosedIcon, permission: 'access:profile_settings', testId: 'nav-privacy-center', flag: null },
      { path: '/help', label: 'Help Center', icon: LifebuoyIcon, permission: 'access:profile_settings', testId: 'nav-help', flag: null },
      { path: '/contact', label: 'Contact Us', icon: ChatBubbleLeftRightIcon, permission: 'access:profile_settings', testId: 'nav-contact', flag: null },
    ],
  },
  {
    id: 'admin',
    label: 'Admin Console',
    icon: ShieldCheckIcon,
    adminOnly: true,
    items: [
      { path: '/admin/worklist', label: 'Worklist', icon: DocumentCheckIcon, permission: 'access:all', testId: 'nav-admin-worklist', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/analytics', label: 'Analytics', icon: ChartBarIcon, permission: 'access:all', testId: 'nav-admin-analytics', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/users', label: 'Users', icon: UsersIcon, permission: 'access:all', testId: 'nav-admin-users', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/invites', label: 'Invite Users', icon: UserPlusIcon, permission: 'access:all', testId: 'nav-admin-invites', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/activity-logs', label: 'Activity Logs', icon: DocumentTextIcon, permission: 'access:all', testId: 'nav-admin-activity-logs', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/verify', label: 'Data Verification', icon: CheckBadgeIcon, permission: 'access:all', testId: 'nav-admin-verify', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/data-tools', label: 'Data Tools', icon: AdjustmentsHorizontalIcon, permission: 'access:all', testId: 'nav-admin-data-tools', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/csv', label: 'CSV Import/Export', icon: DocumentTextIcon, permission: 'access:all', testId: 'nav-admin-csv', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/mentor-approvals', label: 'Mentor Approvals', icon: AcademicCapIcon, permission: 'access:all', testId: 'nav-admin-mentor-approvals', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/groups', label: 'Groups', icon: UserGroupIcon, permission: 'access:all', testId: 'nav-admin-groups', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/news', label: 'News', icon: NewspaperIcon, permission: 'access:all', testId: 'nav-admin-news', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/events/moderation', label: 'Event Moderation', icon: CalendarIcon, permission: 'access:all', testId: 'nav-admin-event-moderation', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/email-templates', label: 'Email Templates', icon: EnvelopeIcon, permission: 'access:all', testId: 'nav-admin-email-templates', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/notifications', label: 'Notification Analytics', icon: BellIcon, permission: 'access:all', testId: 'nav-admin-notifications', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/messaging', label: 'Messaging', icon: ChatBubbleLeftRightIcon, permission: 'access:all', testId: 'nav-admin-messaging', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/payments', label: 'Payments', icon: CurrencyDollarIcon, permission: 'access:all', testId: 'nav-admin-payments', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/campaigns', label: 'Campaigns', icon: MegaphoneIcon, permission: 'access:all', testId: 'nav-admin-campaigns', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/alumni-giving', label: 'Giving', icon: HeartIcon, permission: 'access:all', testId: 'nav-admin-alumni-giving', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/insights', label: 'Insights', icon: SparklesIcon, permission: 'access:all', testId: 'nav-admin-insights', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/settings', label: 'Settings', icon: CogIcon, permission: 'access:all', testId: 'nav-admin-settings', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/breach', label: 'Breach Report', icon: ExclamationTriangleIcon, permission: 'access:all', testId: 'nav-admin-breach', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/support', label: 'Bugs & Issues', icon: TicketIcon, permission: 'access:all', testId: 'nav-admin-support', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
      { path: '/admin/feedback', label: 'Feedback Reports', icon: DocumentTextIcon, permission: 'view:feedback_reports', testId: 'nav-admin-feedback', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
      { path: '/admin/super-admin', label: 'Super Admin', icon: KeyIcon, permission: 'manage_settings', testId: 'nav-admin-super-admin', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
      { path: '/admin/feature-coverage', label: 'Feature Coverage', icon: CheckBadgeIcon, permission: 'manage_settings', testId: 'nav-admin-feature-coverage', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
      { path: '/admin/packages', label: 'Packages', icon: CubeIcon, permission: 'manage_settings', testId: 'nav-admin-packages', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
    ],
  },
];

export default NAV_GROUPS;
