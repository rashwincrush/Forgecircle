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

import { useCallback, useMemo, useState, useEffect } from 'react';
import { useLocation } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useFeatureFlags, useEntitledFeatures } from './usePayments';
import { TIER_GATES } from './useFeatureFlag';
import { NAV_GROUPS, SIDEBAR_COLLAPSE_KEY } from '../navigation/sidebarNav';
import { getRoleHomePath } from '../utils/roleRouting';
import {
  canManagePlacement,
  isAdminLevelUser,
  canAccessAdminConsole,
  canPerformSuperAdminActions,
  isPlatformLevelUser,
  isPlatformSupportUser,
} from '../utils/capabilityAdapter';
import { isEmployer, isStudent, isAlumni, isInstituteAdminOrOwner } from '../utils/roleIdentity';
import { getRoleDisplayLabel } from '../utils/roleLabels';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

/**
 * Decide whether a single nav item should render for the current user.
 * Pure function — no React, no hooks.
 *
 * @param {import('../navigation/sidebarNav').NavItem} item
 * @param {Object} ctx
 * @param {string} ctx.role
 * @param {boolean} ctx.isAdmin
 * @param {boolean} ctx.isAdminLike
 * @param {boolean} ctx.isSuperAdmin
 * @param {boolean} ctx.isPlatformLevel
 * @param {boolean} ctx.isPlacementStaff
 * @param {string} ctx.plan
 * @param {Record<string, boolean>} ctx.featureFlags
 * @param {(perm: string) => boolean} ctx.hasPermission
 * @returns {boolean}
 */
export function filterNavItem(item, ctx) {
  // Role-specific path blocks (preserved from original Navigation.js)
  // FC-UI-12R: Employers can now access Groups (removed /groups block)
  if (isEmployer(ctx.role) && item.path === '/directory') return false;
  // Alumni Giving: only alumni/admin/platform_owner
  if (item.path?.startsWith('/alumni-giving') && !(isAlumni(ctx.role) || ctx.isAdminLike)) return false;
  // Student Placement portal: only student/alumni
  if (item.path?.startsWith('/placement/') && !(isStudent(ctx.role) || isAlumni(ctx.role))) return false;

  // Employer-only items: hidden for non-employers
  if (item.employerOnly && !isEmployer(ctx.role)) return false;
  // Employer-hidden items: hidden for employers (e.g. job-seeker-only pages)
  if (item.employerHidden && isEmployer(ctx.role)) return false;

  // Platform-only items: visible only to platform-level users
  if (item.platformOnly && !ctx.isPlatformLevel) return false;
  // Platform-support-only items: visible only to platform_support role
  if (item.platformSupportOnly && !ctx.isPlatformSupport) return false;
  // Role-exclusive hub flags: visible only to the specific role
  if (item.implementationOnly && ctx.role !== 'implementation_officer') return false;
  if (item.customerSuccessOnly && ctx.role !== 'customer_success_manager') return false;
  if (item.accountManagerOnly && ctx.role !== 'account_manager') return false;

  // Tenant-scoped items: hidden from pure platform-level users (no tenant role)
  if (item.tenantScoped && ctx.isPlatformLevel && !ctx.hasTenantRole) return false;

  // Plan-tier gate (admin/placement staff bypass)
  const requiredPlans = item.flag ? TIER_GATES[item.flag] : undefined;
  const canBypassPlanTier = ctx.isAdminLike || (item.placementOnly && ctx.isPlacementStaff);
  if (requiredPlans && !canBypassPlanTier && !requiredPlans.includes(ctx.plan)) return false;

  // Phase 6: Unified feature access check (async result, fallback to merged flags while loading)
  if (item.flag) {
    if (ctx.featureAccess && item.flag in ctx.featureAccess) {
      if (!ctx.featureAccess[item.flag]) return false;
    } else if (!ctx.featureFlags?.[item.flag]) {
      return false;
    }
  }

  // Admin-only / super-admin-only / institute-admin-only
  // RC-1 fix (2026-08-02): superAdminOnly is now checked independently of adminOnly
  // so platform-only items (e.g. Access Control) can restrict to platform_owner
  // without requiring the admin console gate.
  if (item.adminOnly && !ctx.isAdmin) return false;
  if (item.superAdminOnly && !ctx.isSuperAdmin) return false;
  // Institute-admin-only: hide from coordinators (admin role)
  if (item.instituteAdminOnly && !ctx.isInstituteAdminLevel) return false;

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
  // PO sees Home (PlacementDashboard) + Placement module + Communities (Events, Groups)
  // FC-UI-12: Placement Officer now sees Events and Groups under Communities
  // FC-UI-16: Added 'home' group — PO was missing Dashboard sidebar entry (P1 defect)
  // Contributions is blocked by the /alumni-giving path check in filterNavItem
  // Account actions (Profile, Security, etc.) are in the header profile menu per navigation law
  if (ctx.role === 'placement_officer') {
    const PLACEMENT_ALLOWED_GROUPS = new Set(['home', 'placement', 'communities']);
    return groups
      .filter((group) => PLACEMENT_ALLOWED_GROUPS.has(group.id))
      .map((group) => {
        const visibleItems = group.items.filter((item) => filterNavItem(item, ctx));
        return visibleItems.length > 0 ? { ...group, items: visibleItems } : null;
      })
      .filter(Boolean);
  }

  // Platform Support workspace: role-exclusive sidebar
  // Support agents see only Home (support dashboard) + Support Console.
  // They do NOT see tenant admin hubs, platform operations, or end-user modules.
  if (ctx.role === 'platform_support') {
    const SUPPORT_ALLOWED_GROUPS = new Set(['home', 'platform-support']);
    return groups
      .filter((group) => SUPPORT_ALLOWED_GROUPS.has(group.id))
      .map((group) => {
        const visibleItems = group.items.filter((item) => filterNavItem(item, ctx));
        return visibleItems.length > 0 ? { ...group, items: visibleItems } : null;
      })
      .filter(Boolean);
  }

  // Implementation Officer workspace: role-exclusive sidebar
  // IO sees Home (implementation dashboard) + Implementation Console.
  // Does NOT see Platform Operations, Support Console, or tenant admin hubs.
  if (ctx.role === 'implementation_officer') {
    const IO_ALLOWED_GROUPS = new Set(['home', 'implementation-console']);
    return groups
      .filter((group) => IO_ALLOWED_GROUPS.has(group.id))
      .map((group) => {
        const visibleItems = group.items.filter((item) => filterNavItem(item, ctx));
        return visibleItems.length > 0 ? { ...group, items: visibleItems } : null;
      })
      .filter(Boolean);
  }

  // Customer Success Manager workspace: role-exclusive sidebar
  // CSM sees Home (CSM dashboard) + Customer Success hub.
  if (ctx.role === 'customer_success_manager') {
    const CSM_ALLOWED_GROUPS = new Set(['home', 'customer-success']);
    return groups
      .filter((group) => CSM_ALLOWED_GROUPS.has(group.id))
      .map((group) => {
        const visibleItems = group.items.filter((item) => filterNavItem(item, ctx));
        return visibleItems.length > 0 ? { ...group, items: visibleItems } : null;
      })
      .filter(Boolean);
  }

  // Account Manager workspace: role-exclusive sidebar
  // AM sees Home (AM dashboard) + Account Management hub.
  if (ctx.role === 'account_manager') {
    const AM_ALLOWED_GROUPS = new Set(['home', 'account-management']);
    return groups
      .filter((group) => AM_ALLOWED_GROUPS.has(group.id))
      .map((group) => {
        const visibleItems = group.items.filter((item) => filterNavItem(item, ctx));
        return visibleItems.length > 0 ? { ...group, items: visibleItems } : null;
      })
      .filter(Boolean);
  }

  return groups
    .map((group) => {
      // Group-level filters
      if (group.adminOnly && !ctx.isAdmin) return null;
      // P1-1: Group-level superAdminOnly — hide entire hub for non-super-admins
      if (group.superAdminOnly && !ctx.isSuperAdmin) return null;
      // Institute-admin-only: hide entire hub from coordinators (admin role)
      if (group.instituteAdminOnly && !ctx.isInstituteAdminLevel) return null;
      if (group.placementOnly && !ctx.isPlacementStaff) return null;
      if (group.employerOnly && ctx.role !== 'employer') return null;
      // Group-level employerHidden: hide entire module for employers
      if (group.employerHidden && ctx.role === 'employer') return null;
      // Platform-only groups: visible only to platform-level users
      if (group.platformOnly && !ctx.isPlatformLevel) return null;
      // Platform-support-only groups: visible only to platform_support role
      if (group.platformSupportOnly && !ctx.isPlatformSupport) return null;
      // Role-exclusive hub flags: visible only to the specific role
      if (group.implementationOnly && ctx.role !== 'implementation_officer') return null;
      if (group.customerSuccessOnly && ctx.role !== 'customer_success_manager') return null;
      if (group.accountManagerOnly && ctx.role !== 'account_manager') return null;
      // Tenant-scoped groups: hidden from pure platform-level users (no tenant role)
      if (group.tenantScoped && ctx.isPlatformLevel && !ctx.hasTenantRole) return null;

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
  const { getUserRole, hasPermission, permissions, profile, appContext, tenantRole } = useAuth();
  const { data: featureFlags } = useFeatureFlags();
  const { data: entitledFeatures } = useEntitledFeatures();

  const role = getUserRole();
  const isAdmin = isAdminLevelUser(permissions);
  const isAdminLike = canAccessAdminConsole(permissions);
  const isPlacementStaff = canManagePlacement(permissions);
  const isSuperAdmin = canPerformSuperAdminActions({ permissions });
  const isPlatformLevel = isPlatformLevelUser(permissions);
  const isPlatformSupport = isPlatformSupportUser(role);
  const isInstituteAdminLevel = isInstituteAdminOrOwner(role);
  // A platform-level user who also has a tenant role should still see tenant-scoped items.
  // Pure platform users (no tenant role) get the streamlined sidebar.
  // Exception: ALL platform-level roles (platform_owner, platform_admin, implementation_officer,
  // customer_success_manager, account_manager, platform_support) always get a clean
  // platform-only sidebar. They are platform operators, not tenant users.
  // (W5 fix, 2026-08-05: Extended from PO/PA-only to all platform-level roles to prevent
  // tenant-scoped sidebar item leakage for IO/CSM/AM/PS with secondary tenant roles.)
  const hasTenantRole = isPlatformLevel
    ? false
    : !!(appContext?.tenant_role && appContext.tenant_role !== 'student')
      || !!(tenantRole && tenantRole !== 'student' && !isPlatformLevel);
  const plan = profile?.plan || 'alumni_connect';

  // Merge: entitlements win over global flags (Phase 3 resolution order)
  const mergedFlags = useMemo(
    () => ({ ...(featureFlags || {}), ...(entitledFeatures || {}) }),
    [featureFlags, entitledFeatures]
  );

  // Phase 6: Pre-fetch unified access decisions for all flagged nav items
  const [featureAccess, setFeatureAccess] = useState({});
  const [featureAccessLoading, setFeatureAccessLoading] = useState(false);

  const allFlags = useMemo(() => {
    const flags = new Set();
    NAV_GROUPS.forEach((group) => {
      group.items.forEach((item) => {
        if (item.flag) flags.add(item.flag);
      });
    });
    return Array.from(flags);
  }, []);

  useEffect(() => {
    if (!profile?.id || allFlags.length === 0) {
      setFeatureAccess({});
      return;
    }
    let cancelled = false;
    async function fetchAccess() {
      setFeatureAccessLoading(true);
      try {
        const results = await Promise.all(
          allFlags.map(async (flag) => {
            try {
              const { data, error } = await supabase.rpc('can_access_feature', {
                p_feature_key: flag,
                p_action: 'view',
              });
              if (error) return [flag, null];
              return [flag, data === true];
            } catch (err) {
              logger.warn('Sidebar feature access check failed:', flag, err);
              return [flag, null];
            }
          })
        );
        if (cancelled) return;
        const map = Object.fromEntries(results.filter(([, value]) => value !== null));
        setFeatureAccess(map);
      } finally {
        if (!cancelled) setFeatureAccessLoading(false);
      }
    }
    fetchAccess();
    return () => {
      cancelled = true;
    };
  }, [profile?.id, allFlags]);

  const ctx = useMemo(
    () => ({ role, isAdmin, isAdminLike, isSuperAdmin, isPlatformLevel, isPlatformSupport, isInstituteAdminLevel, hasTenantRole, isPlacementStaff, plan, featureFlags: mergedFlags, featureAccess, hasPermission }),
    [role, isAdmin, isAdminLike, isSuperAdmin, isPlatformLevel, isPlatformSupport, isInstituteAdminLevel, hasTenantRole, isPlacementStaff, plan, mergedFlags, featureAccess, hasPermission]
  );

  const visibleGroups = useMemo(() => {
    const groups = filterNavGroups(NAV_GROUPS, ctx);
    const homePath = getRoleHomePath(role);
    return groups.map((group) => {
      if (group.id !== 'home') return group;
      return {
        ...group,
        items: group.items.map((item) => ({ ...item, path: homePath })),
      };
    });
  }, [ctx, role]);

  const activeGroupId = useMemo(
    () => findActiveGroupId(visibleGroups, location.pathname, location.search),
    [visibleGroups, location.pathname, location.search]
  );

  const isActive = useCallback(
    (path) => isPathActive(path, location.pathname, location.search),
    [location.pathname, location.search]
  );

  // Package-aware role label: admin role shows as Alumni/Placement Coordinator based on package
  const activePackageKeys = useMemo(() => {
    // plan is the tenant's primary package key (e.g. 'alumni_connect', 'placements', 'complete_campus')
    return plan ? [plan] : [];
  }, [plan]);

  const roleLabel = useMemo(
    () => getRoleDisplayLabel(role, activePackageKeys) || 'User',
    [role, activePackageKeys]
  );

  return { visibleGroups, activeGroupId, isActive, roleLabel, role, featureAccessLoading };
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
