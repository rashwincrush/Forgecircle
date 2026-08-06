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
 *   Edge Function, which verifies the caller is platform_owner and mints
 *   a session via the Auth Admin API using the service-role key.
 * - The old approach (client-side signInWithPassword with a hardcoded
 *   fallback password) was a P0 vulnerability — the password was
 *   compiled into the public JS bundle.
 * - These accounts must NEVER exist in production.
 *
 * NOTE: Test accounts were deleted on 2026-07-13. The PERSONAS array
 * is intentionally empty. Add personas back here when you re-seed
 * test accounts via seed-founder-test-accounts.ts.
 */

// Default tenant ID (matches useTenantConfig.js DEFAULT_TENANT_ID)
// Reserved for future multi-tenant support; currently unused but kept for
// config-driven persona tenant scoping when tenants are activated.
const DEFAULT_TENANT = '00000000-0000-0000-0000-000000000001'; // eslint-disable-line no-unused-vars

/**
 * @typedef {Object} Persona
 * @property {string} id — Unique slug for this persona
 * @property {string} label — Display name in the cockpit
 * @property {string} email — Test account email
 * @property {string} role — ForgeCircle role (student|employer|alumni|admin|platform_owner|placement_officer)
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
// Intentionally empty — accounts were deleted on 2026-07-13.
// Re-add personas here after re-seeding test accounts.
export const PERSONAS = [];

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
    roles: ['platform_owner'],
  },
  {
    id: 'packages',
    label: 'Packages',
    route: '/admin/packages',
    icon: 'package',
    description: 'Manage packages, feature mappings, tenant entitlements',
    roles: ['platform_owner'],
  },
  {
    id: 'email-templates',
    label: 'Email Templates',
    route: '/admin/email-templates',
    icon: 'mail',
    description: 'CRUD templates, versioning, rollback, test send',
    roles: ['platform_owner', 'admin'],
  },
  {
    id: 'notifications',
    label: 'Notifications',
    route: '/settings/notifications',
    icon: 'bell',
    description: '7 categories, 3 channels: in-app, email, WhatsApp',
    roles: ['platform_owner', 'admin', 'student', 'employer', 'alumni', 'placement_officer'],
  },
  {
    id: 'white-label',
    label: 'White-Label',
    route: '/platform/access-control',
    icon: 'palette',
    description: 'Branding, custom CSS, tenant colors',
    roles: ['platform_owner'],
  },
  {
    id: 'messages',
    label: 'Messages',
    route: '/messages',
    icon: 'chat',
    description: 'In-app messaging between users',
    roles: ['platform_owner', 'admin', 'student', 'employer', 'alumni', 'placement_officer'],
  },
  {
    id: 'users',
    label: 'User Management',
    route: '/admin/users',
    icon: 'users',
    description: 'Approve, reject, manage all users',
    roles: ['platform_owner', 'admin'],
  },
  {
    id: 'activity-logs',
    label: 'Activity Logs',
    route: '/admin/activity-logs',
    icon: 'list',
    description: 'System-wide audit trail',
    roles: ['platform_owner', 'admin'],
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
    roles: ['student', 'alumni', 'admin', 'platform_owner'],
  },
  {
    id: 'fc-ui-12-communities',
    label: 'Communities (Events + Groups + Contributions)',
    route: '/events',
    icon: 'users',
    description: 'FC-UI-12: Communities parent with Events, Groups, Contributions (role-gated)',
    task: 'FC-UI-12',
    roles: ['student', 'alumni', 'employer', 'admin', 'platform_owner', 'placement_officer'],
  },
  {
    id: 'fc-ui-13-groups',
    label: 'Group Workspace + Employer Participation',
    route: '/groups',
    icon: 'users',
    description: 'FC-UI-13: Group detail with 7 tabs; employers can join/post/comment but not manage',
    task: 'FC-UI-13',
    roles: ['student', 'alumni', 'employer', 'admin', 'platform_owner', 'placement_officer'],
  },
  {
    id: 'fc-ui-14-directory',
    label: 'Directory + My Connections',
    route: '/directory',
    icon: 'users',
    description: 'FC-UI-14: Directory with view switcher — Directory search + My Connections tab',
    task: 'FC-UI-14',
    roles: ['student', 'alumni', 'admin', 'platform_owner'],
  },
  {
    id: 'fc-ui-14-profile',
    label: 'Profile Workspace',
    route: '/directory',
    icon: 'list',
    description: 'FC-UI-14: Profile detail — professional summary, connection state, mentorship link, privacy',
    task: 'FC-UI-14',
    roles: ['student', 'alumni', 'admin', 'platform_owner'],
  },
  {
    id: 'fc-ui-15-header',
    label: 'Header (Messages → Notifications → Profile)',
    route: '/dashboard',
    icon: 'list',
    description: 'FC-UI-15: Locked header order; connection requests deep-link to Directory',
    task: 'FC-UI-15',
    roles: ['student', 'alumni', 'employer', 'admin', 'platform_owner', 'placement_officer'],
  },
  {
    id: 'fc-ui-16-sidebar',
    label: 'Sidebar (Role × Navigation)',
    route: '/dashboard',
    icon: 'list',
    description: 'FC-UI-16: Role-aware sidebar — Placement Officer now has Home + Groups access',
    task: 'FC-UI-16',
    roles: ['student', 'alumni', 'employer', 'admin', 'platform_owner', 'placement_officer'],
  },
  {
    id: 'fc-ui-16-opportunities',
    label: 'Opportunities (Student 3-filter)',
    route: '/jobs',
    icon: 'list',
    description: 'FC-UI-10: Campus Placement / Employer Jobs / Alumni Referrals source filters',
    task: 'FC-UI-10',
    roles: ['student', 'alumni', 'admin', 'platform_owner'],
  },
  {
    id: 'fc-ui-16-employer-postings',
    label: 'My Postings (Employer)',
    route: '/jobs/manage',
    icon: 'list',
    description: 'Employer job management — drafts, active, applicants, offers tabs',
    task: 'FC-UI-09',
    roles: ['employer', 'admin', 'platform_owner'],
  },
  {
    id: 'fc-ui-16-placement',
    label: 'Placement Workspace (PO)',
    route: '/placement-staff/drives',
    icon: 'list',
    description: 'FC-UI-16: Placement Officer — Companies, Drives, Reports, Referrals',
    task: 'FC-UI-16',
    roles: ['placement_officer', 'admin', 'platform_owner'],
  },
  {
    id: 'fc-ui-16-contributions',
    label: 'Contributions (Alumni)',
    route: '/alumni-giving',
    icon: 'flag',
    description: 'FC-UI-12: Alumni giving/contributions — alumni/admin/platform_owner only',
    task: 'FC-UI-12',
    roles: ['alumni', 'admin', 'platform_owner'],
  },
];
