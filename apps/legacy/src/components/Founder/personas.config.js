/**
 * personas.config.js — Canonical test persona definitions for Founder QA Cockpit.
 *
 * ARCHITECTURE: Config-driven so this file is the ONLY place to edit when
 * adding/changing personas. The cockpit UI, RoleplayContext, and seeding
 * script all read from this config. This enables future productization
 * (swap this file for a different product's config).
 *
 * Each persona maps to a real Supabase test account. When the founder
 * clicks a persona, the cockpit signs in as that account via
 * supabase.auth.signInWithPassword() and calls setSession() — real RLS,
 * real data, real writes, real emails, real notifications.
 *
 * SECURITY:
 * - Passwords are NEVER stored in this file or shipped to the client.
 *   Persona swap is handled server-side by the `founder-roleplay-swap`
 *   Edge Function, which verifies the caller is super_admin and mints
 *   a session via the Auth Admin API using the service-role key.
 * - The old approach (client-side signInWithPassword with a hardcoded
 *   fallback password) was a P0 vulnerability — the password was
 *   compiled into the public JS bundle.
 * - These accounts must NEVER exist in production.
 */

// Default tenant ID (matches useTenantConfig.js DEFAULT_TENANT_ID)
const DEFAULT_TENANT = '00000000-0000-0000-0000-000000000001';

/**
 * @typedef {Object} Persona
 * @property {string} id — Unique slug for this persona
 * @property {string} label — Display name in the cockpit
 * @property {string} email — Test account email
 * @property {string} role — ForgeCircle role (student|employer|alumni|admin|super_admin|placement_officer)
 * @property {string} tenantId — Tenant/institution ID
 * @property {string} tenantLabel — Human-readable tenant name
 * @property {string} approvalStatus — approved|pending|rejected
 * @property {string} plan — starter|plus|enterprise (for profile seeding)
 * @property {string} color — Hex color for UI badge
 * @property {string} description — What this persona tests
 * @property {string} [companyName] — For employer personas
 * @property {string} [graduationYear] — For alumni/student personas
 */

/** @type {Persona[]} */
export const PERSONAS = [
  {
    id: 'student',
    label: 'Student',
    email: 'test+student@forgecircle.dev',
    // No password here — swap is server-side via founder-roleplay-swap Edge Function
    role: 'student',
    tenantId: DEFAULT_TENANT,
    tenantLabel: 'Default Institution',
    approvalStatus: 'approved',
    plan: 'starter',
    color: '#8b5cf6',
    description: 'Browse jobs, apply, events, directory, mentorship',
    graduationYear: '2025',
  },
  {
    id: 'employer',
    label: 'Employer',
    email: 'test+employer@forgecircle.dev',
    // No password here — swap is server-side via founder-roleplay-swap Edge Function
    role: 'employer',
    tenantId: DEFAULT_TENANT,
    tenantLabel: 'Default Institution',
    approvalStatus: 'approved',
    plan: 'starter',
    color: '#f59e0b',
    description: 'Post jobs, manage applications, company profile, hosted events',
    companyName: 'ForgeCircle Test Corp',
  },
  {
    id: 'alumni',
    label: 'Alumni',
    email: 'test+alumni@forgecircle.dev',
    // No password here — swap is server-side via founder-roleplay-swap Edge Function
    role: 'alumni',
    tenantId: DEFAULT_TENANT,
    tenantLabel: 'Default Institution',
    approvalStatus: 'approved',
    plan: 'starter',
    color: '#3b82f6',
    description: 'Alumni directory, mentorship, job leads, giving, events',
    graduationYear: '2020',
  },
  {
    id: 'placement',
    label: 'Placement Officer',
    email: 'test+placement@forgecircle.dev',
    // No password here — swap is server-side via founder-roleplay-swap Edge Function
    role: 'placement_officer',
    tenantId: DEFAULT_TENANT,
    tenantLabel: 'Default Institution',
    approvalStatus: 'approved',
    plan: 'starter',
    color: '#10b981',
    description: 'Placement drives, company CRM, reports, eligibility',
  },
  {
    id: 'admin',
    label: 'Admin',
    email: 'test+admin@forgecircle.dev',
    // No password here — swap is server-side via founder-roleplay-swap Edge Function
    role: 'admin',
    tenantId: DEFAULT_TENANT,
    tenantLabel: 'Default Institution',
    approvalStatus: 'approved',
    plan: 'starter',
    color: '#ef4444',
    description: 'User approvals, content moderation, analytics, settings',
  },
  {
    id: 'super_admin',
    label: 'Super Admin (You)',
    email: 'test+superadmin@forgecircle.dev',
    // No password here — swap is server-side via founder-roleplay-swap Edge Function
    role: 'super_admin',
    tenantId: DEFAULT_TENANT,
    tenantLabel: 'Default Institution',
    approvalStatus: 'approved',
    plan: 'enterprise',
    color: '#ec4899',
    description: 'Full access — packages, feature flags, super admin panel',
  },
  {
    id: 'pending-employer',
    label: 'Pending Employer',
    email: 'test+pending-employer@forgecircle.dev',
    // No password here — swap is server-side via founder-roleplay-swap Edge Function
    role: 'employer',
    tenantId: DEFAULT_TENANT,
    tenantLabel: 'Default Institution',
    approvalStatus: 'pending',
    plan: 'starter',
    color: '#f97316',
    description: 'Unapproved employer — tests gated state, pending screen',
    companyName: 'Pending Corp',
  },
  {
    id: 'rejected-student',
    label: 'Rejected Student',
    email: 'test+rejected-student@forgecircle.dev',
    // No password here — swap is server-side via founder-roleplay-swap Edge Function
    role: 'student',
    tenantId: DEFAULT_TENANT,
    tenantLabel: 'Default Institution',
    approvalStatus: 'rejected',
    plan: 'starter',
    color: '#dc2626',
    description: 'Rejected student — tests rejection page, blocked actions',
    graduationYear: '2025',
  },
];

/**
 * Get a persona by ID.
 * @param {string} id
 * @returns {Persona|undefined}
 */
export function getPersonaById(id) {
  return PERSONAS.find((p) => p.id === id);
}

/**
 * Get a persona by email (used during seeding to find matching profile).
 * @param {string} email
 * @returns {Persona|undefined}
 */
export function getPersonaByEmail(email) {
  return PERSONAS.find((p) => p.email === email);
}

/**
 * System dashboard panels configuration.
 * Each panel links to or embeds an existing admin console.
 */
export const SYSTEM_PANELS = [
  {
    id: 'feature-flags',
    label: 'Feature Flags',
    route: '/admin/feature-coverage',
    icon: 'flag',
    description: 'DB-backed flags, entitlements, tier gates',
    roles: ['super_admin'],
  },
  {
    id: 'packages',
    label: 'Packages',
    route: '/admin/packages',
    icon: 'package',
    description: 'Manage packages, feature mappings, tenant entitlements',
    roles: ['super_admin'],
  },
  {
    id: 'email-templates',
    label: 'Email Templates',
    route: '/admin/email-templates',
    icon: 'mail',
    description: 'CRUD templates, versioning, rollback, test send',
    roles: ['super_admin', 'admin'],
  },
  {
    id: 'notifications',
    label: 'Notifications',
    route: '/settings/notifications',
    icon: 'bell',
    description: '7 categories, 3 channels: in-app, email, Telegram',
    roles: ['super_admin', 'admin', 'student', 'employer', 'alumni', 'placement_officer'],
  },
  {
    id: 'white-label',
    label: 'White-Label',
    route: '/admin/super-admin',
    icon: 'palette',
    description: 'Branding, custom CSS, tenant colors',
    roles: ['super_admin'],
  },
  {
    id: 'messages',
    label: 'Messages',
    route: '/messages',
    icon: 'chat',
    description: 'In-app messaging between users',
    roles: ['super_admin', 'admin', 'student', 'employer', 'alumni', 'placement_officer'],
  },
  {
    id: 'users',
    label: 'User Management',
    route: '/admin/users',
    icon: 'users',
    description: 'Approve, reject, manage all users',
    roles: ['super_admin', 'admin'],
  },
  {
    id: 'activity-logs',
    label: 'Activity Logs',
    route: '/admin/activity-logs',
    icon: 'list',
    description: 'System-wide audit trail',
    roles: ['super_admin', 'admin'],
  },
];

/**
 * UI Recovery Quick Access — FC-UI-11 through FC-UI-16
 * Maps every updated screen to a direct link so the founder can
 * switch persona → click → see the updated screen instantly.
 *
 * `roles` = which persona roles can actually access this screen.
 * The cockpit shows all links but greys out ones the active persona can't access.
 */
export const UI_RECOVERY_SCREENS = [
  {
    id: 'fc-ui-11-mentorship',
    label: 'Mentorship Workspace',
    route: '/mentorship',
    icon: 'check',
    description: 'FC-UI-11: Single workspace with tabs — Discover, Requests, My Mentorship, Sessions, Profile',
    task: 'FC-UI-11',
    roles: ['student', 'alumni', 'admin', 'super_admin'],
  },
  {
    id: 'fc-ui-12-communities',
    label: 'Communities (Events + Groups + Contributions)',
    route: '/events',
    icon: 'users',
    description: 'FC-UI-12: Communities parent with Events, Groups, Contributions (role-gated)',
    task: 'FC-UI-12',
    roles: ['student', 'alumni', 'employer', 'admin', 'super_admin', 'placement_officer'],
  },
  {
    id: 'fc-ui-13-groups',
    label: 'Group Workspace + Employer Participation',
    route: '/groups',
    icon: 'users',
    description: 'FC-UI-13: Group detail with 7 tabs; employers can join/post/comment but not manage',
    task: 'FC-UI-13',
    roles: ['student', 'alumni', 'employer', 'admin', 'super_admin', 'placement_officer'],
  },
  {
    id: 'fc-ui-14-directory',
    label: 'Directory + My Connections',
    route: '/directory',
    icon: 'users',
    description: 'FC-UI-14: Directory with view switcher — Directory search + My Connections tab',
    task: 'FC-UI-14',
    roles: ['student', 'alumni', 'admin', 'super_admin'],
  },
  {
    id: 'fc-ui-14-profile',
    label: 'Profile Workspace',
    route: '/directory',
    icon: 'list',
    description: 'FC-UI-14: Profile detail — professional summary, connection state, mentorship link, privacy',
    task: 'FC-UI-14',
    roles: ['student', 'alumni', 'admin', 'super_admin'],
  },
  {
    id: 'fc-ui-15-header',
    label: 'Header (Messages → Notifications → Profile)',
    route: '/dashboard',
    icon: 'list',
    description: 'FC-UI-15: Locked header order; connection requests deep-link to Directory',
    task: 'FC-UI-15',
    roles: ['student', 'alumni', 'employer', 'admin', 'super_admin', 'placement_officer'],
  },
  {
    id: 'fc-ui-16-sidebar',
    label: 'Sidebar (Role × Navigation)',
    route: '/dashboard',
    icon: 'list',
    description: 'FC-UI-16: Role-aware sidebar — Placement Officer now has Home + Groups access',
    task: 'FC-UI-16',
    roles: ['student', 'alumni', 'employer', 'admin', 'super_admin', 'placement_officer'],
  },
  {
    id: 'fc-ui-16-opportunities',
    label: 'Opportunities (Student 3-filter)',
    route: '/jobs',
    icon: 'list',
    description: 'FC-UI-10: Campus Placement / Employer Jobs / Alumni Referrals source filters',
    task: 'FC-UI-10',
    roles: ['student', 'alumni', 'admin', 'super_admin'],
  },
  {
    id: 'fc-ui-16-employer-postings',
    label: 'My Postings (Employer)',
    route: '/jobs/manage',
    icon: 'list',
    description: 'Employer job management — drafts, active, applicants, offers tabs',
    task: 'FC-UI-09',
    roles: ['employer', 'admin', 'super_admin'],
  },
  {
    id: 'fc-ui-16-placement',
    label: 'Placement Workspace (PO)',
    route: '/admin/placement-drives',
    icon: 'list',
    description: 'FC-UI-16: Placement Officer — Companies, Drives, Reports, Referrals',
    task: 'FC-UI-16',
    roles: ['placement_officer', 'admin', 'super_admin'],
  },
  {
    id: 'fc-ui-16-contributions',
    label: 'Contributions (Alumni)',
    route: '/alumni-giving',
    icon: 'flag',
    description: 'FC-UI-12: Alumni giving/contributions — alumni/admin/super_admin only',
    task: 'FC-UI-12',
    roles: ['alumni', 'admin', 'super_admin'],
  },
];
