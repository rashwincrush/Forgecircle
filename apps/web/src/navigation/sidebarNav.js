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
 * IA Principle (FC-UI-04):
 * - Sidebar = module-level navigation only.
 * - Sub-features that are tabs/query-params in the body are NOT listed in the sidebar.
 * - Single-item groups render as direct links (no expand/collapse).
 * - Multi-item groups (3+ genuine sub-modules) render as expandable accordions.
 * - Actions (Post Job, Invite) are header CTA buttons, not sidebar items.
 *
 * Security note: This config is UX only. Route guards (ProtectedRoute, AdminGate,
 * FeatureGate) and RLS remain the source of truth for authorization. Hiding a nav
 * item here does NOT block the route.
 */

import {
  UsersIcon,
  CalendarIcon,
  BriefcaseIcon,
  AcademicCapIcon,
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
  Squares2X2Icon,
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
  FlagIcon,
  HomeIcon,
  LifebuoyIcon,
  EyeIcon,
  ShareIcon,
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
 * @property {boolean} [instituteAdminOnly] — visible only to institute_admin and institute_owner (not coordinators)
 * @property {boolean} [placementOnly]
 * @property {boolean} [employerOnly]
 * @property {boolean} [employerHidden]
 * @property {boolean} [platformOnly] — visible only to platform-level users (platform_owner, platform_admin)
 * @property {boolean} [platformSupportOnly] — visible only to platform_support role
 * @property {boolean} [tenantScoped] — tenant-scoped item, hidden from platform-level users who don't also have a tenant role
 * @property {boolean} [danger] — P2-3: marks high-risk items for visual danger-zone treatment
 */

/**
 * @typedef {Object} NavGroup
 * @property {string} id
 * @property {string} label
 * @property {React.ComponentType<{ className?: string }>} icon
 * @property {string} [path] — FC-UI-10R: optional default path for the parent label (navigates + expands)
 * @property {NavItem[]} items
 * @property {boolean} [adminOnly]
 * @property {boolean} [superAdminOnly] — P1-1: entire hub is super-admin-only
 * @property {boolean} [placementOnly]
 * @property {boolean} [employerOnly]
 * @property {boolean} [employerHidden]
 * @property {boolean} [platformOnly] — entire group visible only to platform-level users
 * @property {boolean} [platformSupportOnly] — visible only to platform_support role
 * @property {boolean} [tenantScoped] — group is tenant-scoped, hidden from pure platform-level users
 */

/** @type {NavGroup[]} */
export const NAV_GROUPS = [
  // ─── HOME (1 item → direct link; path is rewritten to getRoleHomePath(role) in useSidebarNavigation) ───
  // FC-UI-16: Every role gets a Home/Dashboard entry at the top of the sidebar.
  // The path '/dashboard' is a placeholder — useSidebarNavigation rewrites it to
  // the role-specific home (e.g. /placement-dashboard, /admin-dashboard).
  {
    id: 'home',
    label: 'Home',
    icon: HomeIcon,
    items: [
      { path: '/dashboard', label: 'Dashboard', icon: HomeIcon, permission: 'access:dashboard', testId: 'nav-home', flag: null },
    ],
  },

  // ─── DIRECTORY (1 item → direct link; FC-UI-14: body has Directory/Connections view switcher) ───
  {
    id: 'directory',
    label: 'Directory',
    icon: UsersIcon,
    employerHidden: true,
    tenantScoped: true,
    items: [
      { path: '/directory', label: 'Alumni Directory', icon: UsersIcon, permission: 'directory.alumni.view', testId: 'nav-directory', flag: 'directory_enabled' },
    ],
  },

  // ─── OPPORTUNITIES (student: 3 source-filtered children; employer: 1 manage link) ───
  // FC-UI-10R: Student Opportunities IA — one coherent opportunity system.
  // Parent "Opportunities" opens /jobs (all opportunities).
  // Students see exactly 3 children: Campus Placements / Company Jobs / Alumni Referrals.
  // Employers see My Postings only.
  {
    id: 'opportunities',
    label: 'Opportunities',
    icon: BriefcaseIcon,
    path: '/jobs',
    tenantScoped: true,
    items: [
      // Students/Alumni: Campus Placements (drive-linked jobs only)
      { path: '/jobs?source=campus', label: 'Campus Placements', icon: AcademicCapIcon, permission: 'view:jobs', testId: 'nav-jobs-campus', flag: 'jobs_enabled', employerHidden: true },
      // Students/Alumni: Company Jobs (employer-posted only)
      { path: '/jobs?source=employer', label: 'Company Jobs', icon: BuildingOffice2Icon, permission: 'view:jobs', testId: 'nav-jobs-employer', flag: 'jobs_enabled', employerHidden: true },
      // Students/Alumni: Alumni Referrals (alumni-shared leads only)
      { path: '/jobs?source=alumni', label: 'Alumni Referrals', icon: UserPlusIcon, permission: 'view:jobs', testId: 'nav-jobs-alumni', flag: 'jobs_enabled', employerHidden: true },
      // Students/Alumni: Saved Jobs (bookmarked jobs)
      { path: '/jobs/saved', label: 'Saved Jobs', icon: HeartIcon, permission: 'view:jobs', testId: 'nav-jobs-saved', flag: 'jobs_enabled', employerHidden: true },
      // Students/Alumni: Job Alerts
      { path: '/jobs/alerts', label: 'Job Alerts', icon: BellIcon, permission: 'view:jobs', testId: 'nav-jobs-alerts', flag: 'job_alerts_enabled', employerHidden: true },
      // Alumni: Share an Opportunity (simplified posting form)
      { path: '/jobs/share', label: 'Share Opportunity', icon: ShareIcon, permission: 'post:jobs', testId: 'nav-jobs-share', flag: 'jobs_enabled', employerHidden: true },
      // Alumni: My Posts
      { path: '/jobs/manage', label: 'My Posts', icon: ClipboardDocumentCheckIcon, permission: 'post:jobs', testId: 'nav-jobs-my-posts', flag: 'jobs_enabled', employerHidden: true },
      // Employers: manage postings (single entry point, body has tabs for Drafts/Offers/Applicants)
      { path: '/jobs/manage', label: 'My Job Postings', icon: ClipboardDocumentCheckIcon, permission: 'post:jobs', testId: 'nav-manage-postings', flag: 'jobs_enabled', employerOnly: true },
    ],
  },

  // ─── COMPANY (1 item → direct link; body has tabs for Details/Hiring Team) ───
  {
    id: 'employer-company',
    label: 'Company',
    icon: BuildingOffice2Icon,
    employerOnly: true,
    items: [
      { path: '/company', label: 'Company Profile', icon: BuildingOffice2Icon, permission: 'manage:company_profile', testId: 'nav-company-details', flag: null, employerOnly: true },
    ],
  },

  // ─── PLACEMENT (5 items → expandable; genuine sub-modules for placement staff) ───
  // P3-3: Parent has a path so clicking it navigates to drives list
  {
    id: 'placement',
    label: 'Placement',
    icon: BuildingOffice2Icon,
    path: '/placement-staff/drives',
    placementOnly: true,
    employerHidden: true,
    tenantScoped: true,
    items: [
      { path: '/placement-staff/companies', label: 'Companies', icon: BuildingOffice2Icon, permission: 'manage:company_crm', testId: 'nav-admin-companies', flag: 'placements_enabled', placementOnly: true },
      { path: '/placement-staff/drives', label: 'Drives', icon: RocketLaunchIcon, permission: 'manage:placement_drives', testId: 'nav-admin-placement-drives', flag: 'placements_enabled', placementOnly: true },
      { path: '/placement-staff/outcomes', label: 'Outcome Evidence', icon: ChartBarIcon, permission: 'view:placement_reports', testId: 'nav-admin-outcomes', flag: 'outcome_evidence_center_enabled', placementOnly: true },
      { path: '/placement-staff/referrals', label: 'Referral Impact', icon: UserPlusIcon, permission: 'manage:placement_drives', testId: 'nav-admin-placement-referrals', flag: 'placements_enabled', placementOnly: true },
      { path: '/placement-staff/audit-trail', label: 'Audit Trail', icon: ChartBarIcon, permission: 'view:placement_reports', testId: 'nav-admin-placement-audit-trail', flag: 'placements_enabled', placementOnly: true },
    ],
  },

  // FC-UI-10: Student Placement sidebar group REMOVED.
  // Students access campus placement opportunities via Opportunities → Campus Placement.
  // The /placement/drives route still exists for direct URL access and is linked
  // from the Campus Placement view when no drive-linked jobs are found.

  // ─── MENTORSHIP (1 item → direct link; body has tabs for Find/Requests/Sessions/Settings) ───
  {
    id: 'mentorship',
    label: 'Mentorship',
    icon: AcademicCapIcon,
    employerHidden: true,
    tenantScoped: true,
    items: [
      { path: '/mentorship', label: 'Mentorship', icon: AcademicCapIcon, permission: 'request:mentorship', testId: 'nav-mentorship', flag: 'mentorship_enabled' },
    ],
  },

  // ─── COMMUNITIES (parent: Events + Groups + Contributions) ───
  // FC-UI-12: Communities is the participation parent.
  //   Events = event participation/workspace
  //   Groups = group/community workspace
  //   Contributions = existing contribution experience (role-gated)
  // Messages stays in the global header (MessagesPopover) per navigation law:
  //   Header = messages, notifications, profile.
  {
    id: 'communities',
    label: 'Communities',
    icon: UserGroupIcon,
    tenantScoped: true,
    items: [
      { path: '/events', label: 'Events', icon: CalendarIcon, permission: 'access:events', testId: 'nav-events', flag: 'events_enabled' },
      { path: '/groups', label: 'Groups', icon: UserGroupIcon, permission: 'access:groups', testId: 'nav-groups', flag: 'groups_enabled', employerHidden: true },
      // Contributions: alumni/admin/platform_owner only (role-gated via filterNavItem path check)
      { path: '/alumni-giving', label: 'Contributions', icon: HeartIcon, permission: 'access:profile_settings', testId: 'nav-contributions', flag: 'alumni_giving_enabled' },
    ],
  },

  // ─── ACCOUNT group removed from sidebar per navigation law ───
  // Profile, Help, Contact, Security, Notification Settings are now in the
  // header profile menu (Header.js user dropdown).
  //   Header = messages, notifications, profile.
  //   Sidebar = durable modules only.

  // ─── ADMIN HUB GROUPS (6 expandable groups, 26 items total) ───
  // Restructured from a single flat 26-item group into 6 hub groups
  // per navigation law: Sidebar = durable modules only.
  // Each hub is an expandable accordion. All existing routes remain
  // directly accessible — no routes were changed or removed.

  // Hub 1: People (3 items)
  {
    id: 'admin-people',
    label: 'People',
    icon: UsersIcon,
    adminOnly: true,
    tenantScoped: true,
    items: [
      { path: '/admin/users', label: 'Users', icon: UsersIcon, permission: 'tenant.members.manage', testId: 'nav-admin-users', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/invites', label: 'Invite Users', icon: UserPlusIcon, permission: 'tenant.members.manage', testId: 'nav-admin-invites', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/activity-logs', label: 'Activity Logs', icon: DocumentTextIcon, permission: 'admin.console.access', testId: 'nav-admin-activity-logs', flag: 'admin_console_enabled', adminOnly: true },
    ],
  },

  // Hub 2: Moderation (4 items — approval workflows only)
  // Split from former "Content & Approvals" (7 items) per Miller's Law (7±2)
  // Moderation = approval/rejection workflows; Content = publishing management
  {
    id: 'admin-moderation',
    label: 'Moderation',
    icon: DocumentCheckIcon,
    adminOnly: true,
    tenantScoped: true,
    items: [
      { path: '/admin/worklist', label: 'Approval Inbox', icon: DocumentCheckIcon, permission: 'tenant.content.moderate', testId: 'nav-admin-worklist', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/jobs/pending', label: 'Job Approvals', icon: BriefcaseIcon, permission: 'tenant.content.moderate', testId: 'nav-admin-jobs-pending', flag: 'jobs_enabled', adminOnly: true },
      { path: '/admin/mentor-approvals', label: 'Mentorship Approvals', icon: AcademicCapIcon, permission: 'tenant.content.moderate', testId: 'nav-admin-mentor-approvals', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/directory/moderation', label: 'Directory Profiles', icon: UsersIcon, permission: 'tenant.content.moderate', testId: 'nav-admin-directory-moderation', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/groups', label: 'Group Moderation', icon: UserGroupIcon, permission: 'tenant.content.moderate', testId: 'nav-admin-groups', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/events/moderation', label: 'Event Moderation', icon: CalendarIcon, permission: 'tenant.content.moderate', testId: 'nav-admin-event-moderation', flag: 'events_enabled', adminOnly: true },
    ],
  },

  // Hub 2b: Content (3 items — publishing & campaigns)
  {
    id: 'admin-content',
    label: 'Content',
    icon: NewspaperIcon,
    adminOnly: true,
    tenantScoped: true,
    items: [
      { path: '/admin/news', label: 'News', icon: NewspaperIcon, permission: 'tenant.content.moderate', testId: 'nav-admin-news', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/campaigns', label: 'Campaigns', icon: MegaphoneIcon, permission: 'tenant.content.moderate', testId: 'nav-admin-campaigns', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/alumni-giving', label: 'Giving Reports', icon: HeartIcon, permission: 'tenant.content.moderate', testId: 'nav-admin-alumni-giving', flag: 'admin_console_enabled', adminOnly: true },
    ],
  },

  // Hub 3: Analytics (3 items)
  {
    id: 'admin-analytics',
    label: 'Analytics',
    icon: ChartBarIcon,
    adminOnly: true,
    tenantScoped: true,
    items: [
      { path: '/admin/analytics', label: 'Analytics', icon: ChartBarIcon, permission: 'admin.console.access', testId: 'nav-admin-analytics', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/notifications', label: 'Notification Analytics', icon: BellIcon, permission: 'admin.console.access', testId: 'nav-admin-notifications', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/insights', label: 'Insights', icon: SparklesIcon, permission: 'admin.console.access', testId: 'nav-admin-insights', flag: 'admin_console_enabled', adminOnly: true },
    ],
  },

  // Hub 4: Data Tools (3 items)
  {
    id: 'admin-data',
    label: 'Data Tools',
    icon: AdjustmentsHorizontalIcon,
    adminOnly: true,
    tenantScoped: true,
    items: [
      { path: '/admin/verify', label: 'Data Verification', icon: CheckBadgeIcon, permission: 'admin.console.access', testId: 'nav-admin-verify', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/data-tools', label: 'Data Tools', icon: AdjustmentsHorizontalIcon, permission: 'admin.console.access', testId: 'nav-admin-data-tools', flag: 'admin_console_enabled', adminOnly: true },
      { path: '/admin/csv', label: 'CSV Import/Export', icon: DocumentTextIcon, permission: 'admin.console.access', testId: 'nav-admin-csv', flag: 'admin_console_enabled', adminOnly: true },
    ],
  },

  // Hub 5: Institution Settings (2 items — institute_admin/owner only, institution-scoped)
  // Renamed from "Platform Settings" — these are institution-level settings, not platform-level
  // Coordinators (admin role) do NOT see this hub — only institute_admin and institute_owner.
  {
    id: 'admin-governance',
    label: 'Institution Settings',
    icon: CogIcon,
    instituteAdminOnly: true,
    tenantScoped: true,
    items: [
      { path: '/admin/settings', label: 'Settings', icon: CogIcon, permission: 'admin.console.manage_settings', testId: 'nav-admin-settings', flag: 'admin_console_enabled', instituteAdminOnly: true },
      { path: '/admin/email-templates', label: 'Email Templates', icon: EnvelopeIcon, permission: 'admin.console.manage_settings', testId: 'nav-admin-email-templates', flag: 'admin_console_enabled', instituteAdminOnly: true },
    ],
  },

  // Hub 6: Security & Support (3 items — admin-only, no more mixed permissions)
  // P1-1: Super-admin-only items (Bugs & Issues, Feedback Reports, Packages) moved to Hub 7.
  // Note: Breach Report and Support Tickets are platform-relevant, so this group
  // is NOT marked tenantScoped — individual items handle their own visibility.
  {
    id: 'admin-security',
    label: 'Security & Support',
    adminOnly: true,
    icon: ShieldCheckIcon,
    items: [
      { path: '/admin/payments', label: 'Payments', icon: CurrencyDollarIcon, permission: 'tenant.settings.manage', testId: 'nav-admin-payments', flag: 'admin_console_enabled', adminOnly: true, tenantScoped: true },
      { path: '/admin/reports', label: 'Content Reports', icon: FlagIcon, permission: 'tenant.content.moderate', testId: 'nav-admin-reports', flag: 'content_reports_enabled', adminOnly: true, tenantScoped: true },
      { path: '/admin/breach', label: 'Breach Report', icon: ExclamationTriangleIcon, permission: 'admin.console.access', testId: 'nav-admin-breach', flag: 'admin_console_enabled', adminOnly: true, danger: true },
    ],
  },

  // Hub 7: Platform Operations (8 items — platform staff, P1-1)
  // Replaces the buried super-admin-only "Platform Owner" hub.
  // Visible to platform-level users (platform_owner, platform_admin).
  // RC-1 fix (2026-08-02): Removed adminOnly flags — platform roles no longer
  // pass isAdmin after platform.tenants.manage was removed from
  // ADMIN_CONSOLE_PERMISSIONS. Gating is now via platformOnly (group) +
  // permission (item). superAdminOnly kept on Access Control for platform_owner.
  {
    id: 'platform-operations',
    label: 'Platform Operations',
    icon: Squares2X2Icon,
    platformOnly: true,
    items: [
      { path: '/platform', label: 'Dashboard', icon: ChartBarIcon, permission: 'platform.tenants.manage', testId: 'nav-platform-dashboard', flag: 'admin_console_enabled', platformOnly: true },
      { path: '/platform/health', label: 'Platform Health', icon: HeartIcon, permission: 'platform.tenants.manage', testId: 'nav-platform-health', flag: 'admin_console_enabled', platformOnly: true },
      { path: '/platform/tenants', label: 'Institutions', icon: BuildingOffice2Icon, permission: 'platform.tenants.manage', testId: 'nav-platform-tenants', flag: 'admin_console_enabled', platformOnly: true },
      { path: '/platform/tenants/new', label: 'Create Institution', icon: PlusIcon, permission: 'platform.tenants.manage', testId: 'nav-platform-tenants-new', flag: 'admin_console_enabled', platformOnly: true },
      { path: '/platform/packages', label: 'Packages', icon: CubeIcon, permission: 'platform.packages.manage', testId: 'nav-platform-packages', flag: 'admin_console_enabled', platformOnly: true },
      { path: '/platform/template-studio', label: 'Template Studio', icon: Squares2X2Icon, permission: 'platform.tenants.manage', testId: 'nav-platform-template-studio', flag: 'admin_console_enabled', platformOnly: true },
      { path: '/platform/users', label: 'Platform Users', icon: UsersIcon, permission: 'platform.users.invite', testId: 'nav-platform-users', flag: 'admin_console_enabled', platformOnly: true },
      { path: '/platform/feature-coverage', label: 'Feature Coverage', icon: CheckBadgeIcon, permission: 'platform.packages.manage', testId: 'nav-platform-feature-coverage', flag: 'admin_console_enabled', platformOnly: true },
      { path: '/platform/sandbox-analytics', label: 'Sandbox Analytics', icon: RocketLaunchIcon, permission: 'platform.tenants.manage', testId: 'nav-platform-sandbox-analytics', flag: 'admin_console_enabled', platformOnly: true },
      { path: '/platform/access-control', label: 'Access Control', icon: KeyIcon, permission: 'platform.security.alert', testId: 'nav-platform-access-control', flag: 'admin_console_enabled', platformOnly: true, danger: true },
      { path: '/platform/settings', label: 'Platform Settings', icon: AdjustmentsHorizontalIcon, permission: 'platform.settings.manage', testId: 'nav-platform-settings', flag: 'admin_console_enabled', platformOnly: true },
      { path: '/support/tickets', label: 'Support Tickets', icon: TicketIcon, permission: 'platform.support.access', testId: 'nav-platform-support', flag: 'support_assistant_enabled', platformOnly: true },
    ],
  },

  // Hub 8: Platform Support (2 items — platform_support role only)
  // Support agents see: Support Tickets + Tenant View-As requests.
  // They do NOT see Platform Operations hub (no platform.tenants.manage permission).
  // They do NOT see tenant-scoped admin hubs (no admin.console.access permission).
  {
    id: 'platform-support',
    label: 'Support Console',
    icon: LifebuoyIcon,
    platformSupportOnly: true,
    items: [
      { path: '/support/tickets', label: 'Support Tickets', icon: TicketIcon, permission: 'platform.support.access', testId: 'nav-support-tickets', flag: 'support_assistant_enabled' },
      { path: '/support/view-as', label: 'Institution View-As', icon: EyeIcon, permission: 'platform.impersonation.start', testId: 'nav-support-view-as', flag: 'support_assistant_enabled' },
    ],
  },

  // Hub 9: Implementation Console (implementation_officer role only)
  // IO manages tenant onboarding: setup tracking, step progression, completion.
  // Does NOT see Platform Operations (no platform.tenants.manage in sidebar filter)
  // or Support Console (not a support agent).
  {
    id: 'implementation-console',
    label: 'Implementation Console',
    icon: ClipboardDocumentCheckIcon,
    implementationOnly: true,
    items: [
      { path: '/implementation', label: 'Dashboard', icon: ChartBarIcon, permission: 'platform.tenants.manage.io', testId: 'nav-implementation-dashboard' },
      { path: '/implementation/onboarding', label: 'Onboarding Queue', icon: RocketLaunchIcon, permission: 'platform.tenants.manage.io', testId: 'nav-implementation-onboarding' },
    ],
  },

  // Hub 10: Customer Success (customer_success_manager role only)
  // CSM manages tenant health, renewals, QBRs, and engagement.
  {
    id: 'customer-success',
    label: 'Customer Success',
    icon: HeartIcon,
    customerSuccessOnly: true,
    items: [
      { path: '/customer-success', label: 'Dashboard', icon: ChartBarIcon, permission: 'platform.tenants.manage.csm', testId: 'nav-csm-dashboard' },
      { path: '/customer-success/health', label: 'Institution Health', icon: HeartIcon, permission: 'platform.tenants.manage.csm', testId: 'nav-csm-health' },
      { path: '/customer-success/renewals', label: 'Renewals', icon: DocumentCheckIcon, permission: 'platform.tenants.manage.csm', testId: 'nav-csm-renewals' },
      { path: '/customer-success/qbrs', label: 'QBRs', icon: CalendarIcon, permission: 'platform.tenants.manage.csm', testId: 'nav-csm-qbrs' },
      { path: '/customer-success/engagement', label: 'Engagement', icon: ChartBarIcon, permission: 'platform.tenants.manage.csm', testId: 'nav-csm-engagement' },
    ],
  },

  // Hub 11: Account Management (account_manager role only)
  // AM manages renewals pipeline, expansion, contracts, and NRR.
  {
    id: 'account-management',
    label: 'Account Management',
    icon: CurrencyDollarIcon,
    accountManagerOnly: true,
    items: [
      { path: '/account-management', label: 'Dashboard', icon: ChartBarIcon, permission: 'platform.tenants.manage.am', testId: 'nav-am-dashboard' },
      { path: '/account-management/renewals', label: 'Renewals Pipeline', icon: DocumentCheckIcon, permission: 'platform.tenants.manage.am', testId: 'nav-am-renewals' },
      { path: '/account-management/expansion', label: 'Expansion', icon: RocketLaunchIcon, permission: 'platform.tenants.manage.am', testId: 'nav-am-expansion' },
      { path: '/account-management/contracts', label: 'Contracts', icon: DocumentTextIcon, permission: 'platform.tenants.manage.am', testId: 'nav-am-contracts' },
      { path: '/account-management/nrr', label: 'NRR Snapshots', icon: ChartBarIcon, permission: 'platform.tenants.manage.am', testId: 'nav-am-nrr' },
    ],
  },
];

export default NAV_GROUPS;
