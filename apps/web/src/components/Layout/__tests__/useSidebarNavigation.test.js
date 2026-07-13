/**
 * @fileoverview Unit tests for sidebar navigation filtering helpers.
 * Covers: 6 roles, empty parent group removal, active parent detection,
 * feature-flag-hidden children, plan-tier gating, employer blocks.
 * Personas: @QAEngineer + @SecurityAudit + @ProductManager
 */

import {
  filterNavItem,
  filterNavGroups,
  findActiveGroupId,
  isPathActive,
} from '../../../hooks/useSidebarNavigation';
import { NAV_GROUPS } from '../../../navigation/sidebarNav';

// ─── Real permission sets (mirrors AuthContext.BASE_PERMISSIONS) ───
const BASE_PERMISSIONS = {
  alumni: [
    'access:dashboard', 'view:jobs', 'apply:jobs', 'post:jobs', 'view:job_applications',
    'access:events', 'view:alumni_directory', 'request:mentorship', 'become:mentor',
    'access:groups', 'access:news', 'message:users', 'access:profile_settings',
    'manage:mentor_profile', 'manage:mentee_requests', 'chat:mentees', 'manage:mentoring_slots',
  ],
  employer: [
    'access:dashboard', 'view:jobs', 'post:jobs', 'manage:jobs', 'view:job_applications',
    'manage:company_profile', 'access:events', 'access:news', 'access:profile_settings',
  ],
  admin: ['access:all', 'access:events', 'events:create'],
  super_admin: ['access:all', 'access:events', 'events:create', 'view:feedback_reports'],
  student: [
    'access:dashboard', 'view:jobs', 'apply:jobs', 'access:events', 'view:alumni_directory',
    'request:mentorship', 'access:groups', 'access:news', 'message:users', 'access:profile_settings',
  ],
  placement_officer: [
    'access:dashboard', 'access:placement', 'manage:company_crm', 'manage:placement_drives',
    'view:placement_reports', 'post:jobs', 'view:jobs', 'access:profile_settings',
  ],
};

// ─── Test context factory ───
const ALL_FLAGS_ON = {
  directory_enabled: true,
  jobs_enabled: true,
  placements_enabled: true,
  outcome_evidence_center_enabled: true,
  mentorship_enabled: true,
  events_enabled: true,
  groups_enabled: true,
  news_enabled: true,
  messaging_enabled: true,
  admin_console_enabled: true,
  content_reports_enabled: true,
  user_warnings_enabled: true,
  support_assistant_enabled: true,
};

const makeCtx = (role, overrides = {}) => {
  const perms = BASE_PERMISSIONS[role] || [];
  const hasPermission = (p) => perms.includes('access:all') || perms.includes(p);
  const isAdmin = role === 'admin' || role === 'super_admin';
  const isAdminLike = role === 'admin' || role === 'super_admin';
  const isPlacementStaff = role === 'admin' || role === 'super_admin' || role === 'placement_officer';
  return {
    role,
    isAdmin,
    isAdminLike,
    isPlacementStaff,
    plan: 'enterprise', // bypass tier gates for role-visibility tests
    featureFlags: ALL_FLAGS_ON,
    hasPermission,
    ...overrides,
  };
};

const groupIds = (groups) => groups.map((g) => g.id);
const itemPaths = (groups) => groups.flatMap((g) => g.items.map((i) => i.path));

// ─── Tests ───

describe('filterNavGroups — role visibility', () => {
  test('student sees Home, Directory, Opportunities, Mentorship, Events, Communities; NOT Placement or Admin', () => {
    const ctx = makeCtx('student');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const ids = groupIds(groups);
    expect(ids).toContain('home');
    expect(ids).toContain('directory');
    expect(ids).toContain('opportunities');
    expect(ids).toContain('mentorship');
    expect(ids).toContain('events');
    expect(ids).toContain('communities');
    expect(ids).not.toContain('placement');
    expect(ids).not.toContain('admin');
  });

  test('alumni sees Home, Directory, Opportunities, Mentorship, Events, Communities; NOT Placement or Admin', () => {
    const ctx = makeCtx('alumni');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const ids = groupIds(groups);
    expect(ids).toContain('home');
    expect(ids).toContain('directory');
    expect(ids).toContain('opportunities');
    expect(ids).toContain('mentorship');
    expect(ids).toContain('events');
    expect(ids).toContain('communities');
    expect(ids).not.toContain('placement');
    expect(ids).not.toContain('admin');
    // Alumni can post jobs — but Post Job is now a header CTA, not a sidebar item (FC-UI-04)
    const paths = itemPaths(groups);
    expect(paths).toContain('/jobs');
  });

  test('employer sees Opportunities (with Post job) and Events; NOT Directory, Groups, Mentorship, Placement, Admin', () => {
    const ctx = makeCtx('employer');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const ids = groupIds(groups);
    expect(ids).toContain('home');
    expect(ids).toContain('opportunities');
    expect(ids).toContain('events');
    // Employer is explicitly blocked from directory and groups paths, but the
    // communities group still renders because employer has access:news (News item).
    expect(ids).not.toContain('directory');
    // communities group survives via News item — verify groups path is NOT present
    const paths = itemPaths(groups);
    expect(paths).not.toContain('/groups');
    expect(paths).not.toContain('/messages'); // employer lacks message:users perm
    expect(paths).toContain('/news'); // employer has access:news
    expect(ids).not.toContain('mentorship'); // no request:mentorship perm
    expect(ids).not.toContain('placement');
    expect(ids).not.toContain('admin');
    // Employer manages postings via sidebar; Post Job is a header CTA (FC-UI-04)
    expect(paths).toContain('/jobs/manage');
    // Employer should NOT see /directory or /groups paths
    expect(paths).not.toContain('/directory');
  });

  test('placement_officer sees Home, Placement group (Companies, Drives, Reports), Communities; NOT Admin Console or Opportunities', () => {
    const ctx = makeCtx('placement_officer');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const ids = groupIds(groups);
    // FC-UI-16: Placement officers see Home (PlacementDashboard), Placement, Communities
    expect(ids).toContain('home');
    expect(ids).toContain('placement');
    expect(ids).toContain('communities');
    expect(ids).not.toContain('opportunities'); // PO does not see student/alumni job filters
    expect(ids).not.toContain('admin'); // placement_officer is not admin
    // Placement group should have the 4 placement items
    const placementGroup = groups.find((g) => g.id === 'placement');
    expect(placementGroup.items.map((i) => i.path)).toEqual([
      '/admin/companies',
      '/admin/placement-drives',
      '/admin/outcomes',
      '/admin/placement-referrals',
    ]);
  });

  test('admin sees Admin hub groups plus standard modules; NOT Placement (admin IS placement staff so placement visible)', () => {
    const ctx = makeCtx('admin');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const ids = groupIds(groups);
    // Admin sees the 6 restructured hub groups (FC-UI-04)
    expect(ids).toContain('admin-people');
    expect(ids).toContain('admin-content');
    expect(ids).toContain('admin-analytics');
    expect(ids).toContain('admin-data');
    expect(ids).toContain('admin-governance');
    expect(ids).toContain('admin-security');
    // admin is in isPlacementStaff, so placement group IS visible
    expect(ids).toContain('placement');
    expect(ids).toContain('directory');
    expect(ids).toContain('opportunities');
  });

  test('super_admin sees Admin hub groups (with super-admin-only Bugs & Issues) plus all standard modules', () => {
    const ctx = makeCtx('super_admin');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const ids = groupIds(groups);
    expect(ids).toContain('admin-people');
    expect(ids).toContain('admin-security');
    expect(ids).toContain('placement');
    expect(ids).toContain('directory');
    // super_admin should see the superAdminOnly "Bugs & Issues" item in admin-security group
    const securityGroup = groups.find((g) => g.id === 'admin-security');
    expect(securityGroup.items.map((i) => i.path)).toContain('/admin/support');
  });

  test('admin does NOT see superAdminOnly /admin/support item', () => {
    const ctx = makeCtx('admin');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const securityGroup = groups.find((g) => g.id === 'admin-security');
    expect(securityGroup.items.map((i) => i.path)).not.toContain('/admin/support');
  });
});

describe('filterNavGroups — empty parent group removal', () => {
  test('all feature flags off → only Home group survives (no flag items)', () => {
    const ctx = makeCtx('student', { featureFlags: {} });
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const ids = groupIds(groups);
    // Home group has items with flag: null, so they survive flag-off state
    expect(ids).toContain('home');
    // Directory, Opportunities, Mentorship, Events, Communities all require flags
    expect(ids).not.toContain('directory');
    expect(ids).not.toContain('opportunities');
    expect(ids).not.toContain('mentorship');
    expect(ids).not.toContain('events');
    expect(ids).not.toContain('communities');
    expect(ids).not.toContain('placement');
    expect(ids).not.toContain('admin');
  });

  test('employer with all flags off → only Home group (no directory/groups/mentorship anyway)', () => {
    const ctx = makeCtx('employer', { featureFlags: {} });
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const ids = groupIds(groups);
    expect(ids).toEqual(['home']);
  });

  test('placement_officer with placements_enabled off → Placement group removed', () => {
    const ctx = makeCtx('placement_officer', {
      featureFlags: { ...ALL_FLAGS_ON, placements_enabled: false, outcome_evidence_center_enabled: false },
    });
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const ids = groupIds(groups);
    expect(ids).not.toContain('placement');
  });
});

describe('filterNavItem — feature flag hidden children', () => {
  test('directory item hidden when directory_enabled flag is off', () => {
    const ctx = makeCtx('alumni', { featureFlags: { ...ALL_FLAGS_ON, directory_enabled: false } });
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const directoryGroup = groups.find((g) => g.id === 'directory');
    // Whole directory group should be gone because all its items require directory_enabled
    expect(directoryGroup).toBeUndefined();
  });

  test('jobs item visible when jobs_enabled is on, hidden when off', () => {
    const ctxOn = makeCtx('student', { featureFlags: { ...ALL_FLAGS_ON, jobs_enabled: true } });
    const groupsOn = filterNavGroups(NAV_GROUPS, ctxOn);
    expect(itemPaths(groupsOn)).toContain('/jobs');

    const ctxOff = makeCtx('student', { featureFlags: { ...ALL_FLAGS_ON, jobs_enabled: false } });
    const groupsOff = filterNavGroups(NAV_GROUPS, ctxOff);
    expect(itemPaths(groupsOff)).not.toContain('/jobs');
    expect(itemPaths(groupsOff)).not.toContain('/my-applications');
    expect(itemPaths(groupsOff)).not.toContain('/jobs/post');
  });
});

describe('filterNavItem — plan tier gating', () => {
  test('starter plan student is blocked from mentorship (mentorship_enabled tier gate)', () => {
    // mentorship_enabled is tier-gated to plus/enterprise/employer_pro
    const ctx = makeCtx('student', { plan: 'starter' });
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const ids = groupIds(groups);
    expect(ids).not.toContain('mentorship');
  });

  test('starter plan student still sees jobs (jobs_enabled has no tier gate)', () => {
    const ctx = makeCtx('student', { plan: 'starter' });
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const paths = itemPaths(groups);
    expect(paths).toContain('/jobs');
  });

  test('admin bypasses tier gate for mentorship even on starter plan', () => {
    const ctx = makeCtx('admin', { plan: 'starter' });
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const ids = groupIds(groups);
    expect(ids).toContain('mentorship');
  });
});

describe('isPathActive — active route matching', () => {
  test('exact match returns true', () => {
    expect(isPathActive('/jobs', '/jobs')).toBe(true);
  });

  test('child route matches parent prefix', () => {
    expect(isPathActive('/jobs', '/jobs/123')).toBe(true);
  });

  test('unrelated path returns false', () => {
    expect(isPathActive('/jobs', '/events')).toBe(false);
  });

  test('query string in nav path is stripped for matching', () => {
    expect(isPathActive('/directory?view=bookmarks', '/directory')).toBe(true);
  });

  test('special case: /jobs highlights on /my-applications', () => {
    expect(isPathActive('/jobs', '/my-applications')).toBe(true);
  });

  test('special case: /profile highlights on /settings/notifications', () => {
    expect(isPathActive('/profile', '/settings/notifications')).toBe(true);
  });

  test('prefix-only matching does not false-positive on siblings', () => {
    expect(isPathActive('/jobs', '/jobs-board')).toBe(false);
  });
});

describe('findActiveGroupId — active parent expansion', () => {
  test('returns opportunities group id when on /jobs', () => {
    const ctx = makeCtx('student');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    expect(findActiveGroupId(groups, '/jobs')).toBe('opportunities');
  });

  test('returns directory group id when on /directory (FC-UI-04: Recent Activity removed from Home)', () => {
    // /directory is now only in the directory group (People Search)
    const ctx = makeCtx('alumni');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    expect(findActiveGroupId(groups, '/directory')).toBe('directory');
  });

  test('returns admin-content group id when on /admin/worklist', () => {
    const ctx = makeCtx('admin');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    expect(findActiveGroupId(groups, '/admin/worklist')).toBe('admin-content');
  });

  test('returns placement group id when on /admin/placement-drives', () => {
    const ctx = makeCtx('placement_officer');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    expect(findActiveGroupId(groups, '/admin/placement-drives')).toBe('placement');
  });

  test('returns null when path matches no visible item', () => {
    const ctx = makeCtx('student');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    expect(findActiveGroupId(groups, '/nonexistent-route')).toBeNull();
  });

  test('returns opportunities when on /my-applications (special case)', () => {
    const ctx = makeCtx('student');
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    expect(findActiveGroupId(groups, '/my-applications')).toBe('opportunities');
  });
});

describe('filterNavItem — security edge cases', () => {
  test('employer cannot see /directory even with permission granted', () => {
    // Even if employer somehow had view:alumni_directory, the role block fires first
    const ctx = makeCtx('employer', {
      hasPermission: () => true, // grant all perms
    });
    const directoryItem = { path: '/directory', permission: 'view:alumni_directory', flag: 'directory_enabled' };
    expect(filterNavItem(directoryItem, ctx)).toBe(false);
  });

  test('employer cannot see /groups even with permission granted', () => {
    const ctx = makeCtx('employer', { hasPermission: () => true });
    const groupsItem = { path: '/groups', permission: 'access:groups', flag: 'groups_enabled' };
    expect(filterNavItem(groupsItem, ctx)).toBe(false);
  });

  test('non-admin cannot see adminOnly items even with permission', () => {
    const ctx = makeCtx('student', { hasPermission: () => true });
    const adminItem = { path: '/admin/worklist', permission: 'access:all', flag: 'admin_console_enabled', adminOnly: true };
    expect(filterNavItem(adminItem, ctx)).toBe(false);
  });

  test('admin cannot see superAdminOnly items', () => {
    const ctx = makeCtx('admin', { hasPermission: () => true });
    const superAdminItem = { path: '/admin/support', permission: 'access:all', flag: 'admin_console_enabled', adminOnly: true, superAdminOnly: true };
    expect(filterNavItem(superAdminItem, ctx)).toBe(false);
  });

  test('non-placement-staff cannot see placementOnly items', () => {
    const ctx = makeCtx('student', { hasPermission: () => true });
    const placementItem = { path: '/admin/companies', permission: 'manage:company_crm', flag: 'placements_enabled', placementOnly: true };
    expect(filterNavItem(placementItem, ctx)).toBe(false);
  });
});
