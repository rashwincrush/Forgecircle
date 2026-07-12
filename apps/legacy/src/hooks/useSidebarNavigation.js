/**
 * useSidebarNavigation.js — Pure filtering helpers + React hook for the
 * role-aware, permission-driven, collapsible sidebar.
 *
 * Pure helpers (filterNavItem, filterNavGroups, findActiveGroupId, isPathActive)
 * are exported so they can be unit-tested without React or any context mocks.
 * The hook (useSidebarNavigation) wires those helpers to the real AuthContext
 * and feature-flag state.
 *
 * Security: This is UX only. Route guards (ProtectedRoute, AdminGate,
 * FeatureGate) and RLS remain authoritative. Hiding a nav item here does NOT
 * block the underlying route.
 */

import { useCallback, useMemo } from 'react';
import { useLocation } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useFeatureFlags, useEntitledFeatures } from './usePayments';
import { TIER_GATES } from './useFeatureFlag';
import { NAV_GROUPS, SIDEBAR_COLLAPSE_KEY } from '../navigation/sidebarNav';

/**
 * Decide whether a single nav item should render for the current user.
 * Pure function — no React, no hooks.
 *
 * @param {import('../navigation/sidebarNav').NavItem} item
 * @param {Object} ctx
 * @param {string} ctx.role
 * @param {boolean} ctx.isAdmin
 * @param {boolean} ctx.isAdminLike
 * @param {boolean} ctx.isPlacementStaff
 * @param {string} ctx.plan
 * @param {Record<string, boolean>} ctx.featureFlags
 * @param {(perm: string) => boolean} ctx.hasPermission
 * @returns {boolean}
 */
export function filterNavItem(item, ctx) {
  // Role-specific path blocks (preserved from original Navigation.js)
  // FC-UI-12R: Employers can now access Groups (removed /groups block)
  if (ctx.role === 'employer' && item.path === '/directory') return false;
  // Alumni Giving: only alumni/admin/super_admin
  if (item.path?.startsWith('/alumni-giving') && !['alumni', 'admin', 'super_admin'].includes(ctx.role)) return false;
  // Student Placement portal: only student/alumni
  if (item.path?.startsWith('/placement/') && !['student', 'alumni'].includes(ctx.role)) return false;

  // Employer-only items: hidden for non-employers
  if (item.employerOnly && ctx.role !== 'employer') return false;
  // Employer-hidden items: hidden for employers (e.g. job-seeker-only pages)
  if (item.employerHidden && ctx.role === 'employer') return false;

  // Plan-tier gate (admin/placement staff bypass)
  const requiredPlans = item.flag ? TIER_GATES[item.flag] : undefined;
  const canBypassPlanTier = ctx.isAdminLike || (item.placementOnly && ctx.isPlacementStaff);
  if (requiredPlans && !canBypassPlanTier && !requiredPlans.includes(ctx.plan)) return false;

  // Feature flag (fail-closed: missing flag = hidden)
  if (item.flag && !ctx.featureFlags?.[item.flag]) return false;

  // Admin-only / super-admin-only
  if (item.adminOnly) {
    if (!ctx.isAdmin) return false;
    if (item.superAdminOnly && ctx.role !== 'super_admin') return false;
  }

  // Placement-only
  if (item.placementOnly && !ctx.isPlacementStaff) return false;

  // Permission check (last — cheapest short-circuit already passed)
  return ctx.hasPermission(item.permission);
}

/**
 * Filter all groups, returning only groups that have at least one visible item.
 * Empty parent groups are removed (per acceptance criterion #4).
 *
 * @param {import('../navigation/sidebarNav').NavGroup[]} groups
 * @param {Object} ctx — same shape as filterNavItem ctx
 * @returns {import('../navigation/sidebarNav').NavGroup[]}
 */
export function filterNavGroups(groups, ctx) {
  // Placement Officer workspace: role-exclusive sidebar
  // PO sees Placement module + Communities (Events, Groups) + scoped Account
  // FC-UI-12: Placement Officer now sees Events and Groups under Communities
  // Contributions is blocked by the /alumni-giving path check in filterNavItem
  if (ctx.role === 'placement_officer') {
    const PLACEMENT_ALLOWED_GROUPS = new Set(['placement', 'communities', 'account']);
    const PLACEMENT_ALLOWED_ACCOUNT_PATHS = new Set([
      '/profile',
      '/profile/security',
      '/notifications',
      '/help',
      '/contact',
    ]);
    return groups
      .filter((group) => PLACEMENT_ALLOWED_GROUPS.has(group.id))
      .map((group) => {
        if (group.id === 'account') {
          const scopedItems = group.items.filter((item) =>
            PLACEMENT_ALLOWED_ACCOUNT_PATHS.has(item.path)
          );
          return scopedItems.length > 0 ? { ...group, items: scopedItems } : null;
        }
        const visibleItems = group.items.filter((item) => filterNavItem(item, ctx));
        return visibleItems.length > 0 ? { ...group, items: visibleItems } : null;
      })
      .filter(Boolean);
  }

  return groups
    .map((group) => {
      // Group-level filters
      if (group.adminOnly && !ctx.isAdmin) return null;
      if (group.placementOnly && !ctx.isPlacementStaff) return null;
      if (group.employerOnly && ctx.role !== 'employer') return null;
      // Group-level employerHidden: hide entire module for employers
      if (group.employerHidden && ctx.role === 'employer') return null;

      const visibleItems = group.items.filter((item) => filterNavItem(item, ctx));
      if (visibleItems.length === 0) return null;
      return { ...group, items: visibleItems };
    })
    .filter(Boolean);
}

/**
 * Path-active matcher. Preserves the special cases from the original
 * Navigation.js (jobs → my-applications, profile → settings/notifications).
 *
 * @param {string} path
 * @param {string} pathname
 * @returns {boolean}
 */
export function isPathActive(path, pathname, search) {
  // Strip query string for matching purposes (e.g. /directory?view=bookmarks)
  const [cleanPath, pathQuery] = path.split('?');
  if (pathname === cleanPath || pathname.startsWith(cleanPath + '/')) {
    // FC-UI-10: For /jobs?source=... items, also match the source query param
    if (cleanPath === '/jobs' && pathQuery) {
      const pathSource = new URLSearchParams(pathQuery).get('source');
      const currentSource = search ? new URLSearchParams(search).get('source') : null;
      if (pathSource !== currentSource) return false;
    }
    return true;
  }
  // Special case: /jobs group should highlight when on /my-applications
  if (cleanPath === '/jobs' && pathname === '/my-applications') return true;
  // Special case: /profile group covers /settings/notifications
  if (cleanPath === '/profile' && (pathname === '/profile' || pathname.startsWith('/profile/') || pathname === '/settings/notifications')) return true;
  return false;
}

/**
 * Find the id of the group that contains the active route.
 * Returns null if no group matches.
 *
 * @param {import('../navigation/sidebarNav').NavGroup[]} visibleGroups
 * @param {string} pathname
 * @returns {string|null}
 */
export function findActiveGroupId(visibleGroups, pathname, search) {
  for (const group of visibleGroups) {
    // FC-UI-10R: Check group.path first (parent default destination)
    if (group.path && isPathActive(group.path, pathname, search)) return group.id;
    for (const item of group.items) {
      if (isPathActive(item.path, pathname, search)) return group.id;
    }
  }
  return null;
}

/**
 * React hook that wires the pure helpers to the real AuthContext + feature flags.
 * Returns the visible groups, the active group id, and the role label.
 */
export function useSidebarNavigation() {
  const location = useLocation();
  const { getUserRole, hasPermission, isAdmin, profile } = useAuth();
  const { data: featureFlags } = useFeatureFlags();
  const { data: entitledFeatures } = useEntitledFeatures();

  const role = getUserRole();
  const isAdminLike = role === 'admin' || role === 'super_admin' || role === 'placement_officer';
  const isPlacementStaff = role === 'admin' || role === 'super_admin' || role === 'placement_officer';
  const plan = profile?.plan || 'starter';

  // Merge: entitlements win over global flags (Phase 3 resolution order)
  const mergedFlags = useMemo(
    () => ({ ...(featureFlags || {}), ...(entitledFeatures || {}) }),
    [featureFlags, entitledFeatures]
  );

  const ctx = useMemo(
    () => ({ role, isAdmin, isAdminLike, isPlacementStaff, plan, featureFlags: mergedFlags, hasPermission }),
    [role, isAdmin, isAdminLike, isPlacementStaff, plan, mergedFlags, hasPermission]
  );

  const visibleGroups = useMemo(() => filterNavGroups(NAV_GROUPS, ctx), [ctx]);

  const activeGroupId = useMemo(
    () => findActiveGroupId(visibleGroups, location.pathname, location.search),
    [visibleGroups, location.pathname, location.search]
  );

  const isActive = useCallback(
    (path) => isPathActive(path, location.pathname, location.search),
    [location.pathname, location.search]
  );

  const roleLabel = useMemo(() => {
    if (role === 'super_admin') return 'Super Admin';
    if (role === 'admin') return 'Administrator';
    if (role === 'employer') return 'Employer';
    if (role === 'student') return 'Student';
    if (role === 'alumni') return 'Alumni';
    if (role === 'placement_officer') return 'Placement Officer';
    return 'User';
  }, [role]);

  return { visibleGroups, activeGroupId, isActive, roleLabel, role };
}

/**
 * Read/write the sidebar collapse preference in localStorage.
 * Safe against private-mode / disabled storage.
 * Defaults to expanded (false) when no preference is stored.
 */
export function readCollapsedPreference() {
  try {
    const stored = localStorage.getItem(SIDEBAR_COLLAPSE_KEY);
    if (stored === null) return false; // default: expanded
    return stored === 'true';
  } catch {
    return false;
  }
}

export function writeCollapsedPreference(value) {
  try {
    localStorage.setItem(SIDEBAR_COLLAPSE_KEY, String(value));
  } catch {
    // localStorage may be unavailable (private mode) — non-fatal
  }
}
