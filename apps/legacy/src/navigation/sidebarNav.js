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
 * - Optional item flags: adminOnly, superAdminOnly, placementOnly.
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
 */

/**
 * @typedef {Object} NavGroup
 * @property {string} id
 * @property {string} label
 * @property {React.ComponentType<{ className?: string }>} icon
 * @property {NavItem[]} items
 * @property {boolean} [adminOnly]
 * @property {boolean} [placementOnly]
 */

/** @type {NavGroup[]} */
export const NAV_GROUPS = [
  {
    id: 'home',
    label: 'Home',
    icon: HomeIcon,
    items: [
      { path: '/dashboard', label: 'Dashboard', icon: HomeIcon, permission: 'access:dashboard', testId: 'nav-dashboard', flag: null },
      { path: '/directory', label: 'Recent Activity', icon: ChartBarIcon, permission: 'access:dashboard', testId: 'nav-recent-activity', flag: null },
    ],
  },
  {
    id: 'directory',
    label: 'Alumni Directory',
    icon: UsersIcon,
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
      { path: '/jobs', label: 'Jobs', icon: BriefcaseIcon, permission: 'view:jobs', testId: 'nav-jobs', flag: 'jobs_enabled' },
      { path: '/my-applications', label: 'Applications', icon: DocumentCheckIcon, permission: 'view:jobs', testId: 'nav-applications', flag: 'jobs_enabled' },
      { path: '/jobs/post', label: 'Post job', icon: PlusIcon, permission: 'post:jobs', testId: 'nav-post-job', flag: 'jobs_enabled' },
    ],
  },
  {
    id: 'placement',
    label: 'Placement',
    icon: BuildingOffice2Icon,
    placementOnly: true,
    items: [
      { path: '/admin/companies', label: 'Companies', icon: BuildingOffice2Icon, permission: 'manage:company_crm', testId: 'nav-admin-companies', flag: 'placements_enabled', placementOnly: true },
      { path: '/admin/placement-drives', label: 'Drives', icon: RocketLaunchIcon, permission: 'manage:placement_drives', testId: 'nav-admin-placement-drives', flag: 'placements_enabled', placementOnly: true },
      { path: '/admin/outcomes', label: 'Reports', icon: ChartBarIcon, permission: 'view:placement_reports', testId: 'nav-admin-outcomes', flag: 'outcome_evidence_center_enabled', placementOnly: true },
    ],
  },
  {
    id: 'mentorship',
    label: 'Mentorship',
    icon: AcademicCapIcon,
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
    ],
  },
  {
    id: 'communities',
    label: 'Communities',
    icon: UserGroupIcon,
    items: [
      { path: '/groups', label: 'Groups', icon: UserGroupIcon, permission: 'access:groups', testId: 'nav-groups', flag: 'groups_enabled' },
      { path: '/news', label: 'News', icon: BookmarkIcon, permission: 'access:news', testId: 'nav-news', flag: 'news_enabled' },
      { path: '/messages', label: 'Messages', icon: ChatBubbleLeftRightIcon, permission: 'message:users', testId: 'nav-messages', flag: 'messaging_enabled' },
    ],
  },
  {
    id: 'admin',
    label: 'Admin Console',
    icon: ShieldCheckIcon,
    adminOnly: true,
    items: [
      { path: '/admin/worklist', label: 'Worklist', icon: DocumentCheckIcon, permission: 'access:all', testId: 'nav-admin-worklist', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/invites', label: 'Invite Users', icon: UserPlusIcon, permission: 'access:all', testId: 'nav-admin-invites', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/settings', label: 'Settings', icon: CogIcon, permission: 'access:all', testId: 'nav-admin-settings', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/support', label: 'Bugs & Issues', icon: TicketIcon, permission: 'access:all', testId: 'nav-admin-support', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true },
      { path: '/admin/messaging', label: 'Messaging', icon: ChatBubbleLeftRightIcon, permission: 'access:all', testId: 'nav-admin-messaging', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/alumni-giving', label: 'Giving', icon: HeartIcon, permission: 'access:all', testId: 'nav-admin-alumni-giving', flag: 'admin_console_enabled', adminOnly: true },
    ],
  },
];

export default NAV_GROUPS;
