/**
 * SandboxSidebar — V3 floating sidebar for the sandbox shell.
 *
 * REPLICATES the real V3 sidebar EXACTLY:
 *   - Imports the real NAV_GROUPS from sidebarNav.js
 *   - Uses the same Heroicons (not emojis)
 *   - Uses the same role labels from roleLabels.js
 *   - Filters groups per role using the same logic as useSidebarNavigation
 *   - Same v3-sidebar.css classes and structure
 */

import React, { useState, useMemo } from 'react';
import {
  MagnifyingGlassIcon,
  ChevronDownIcon,
  ChartBarIcon,
  EnvelopeIcon,
  AdjustmentsHorizontalIcon,
  KeyIcon,
  BuildingOffice2Icon,
} from '@heroicons/react/24/outline';
import { useTranslation } from 'react-i18next';
import { NAV_GROUPS } from '../../navigation/sidebarNav';
import { ROLE_LABELS } from '../../utils/roleLabels';
import {
  isEmployer,
  isStudent,
  isAlumni,
  isAdmin,
  isPlacementOfficer,
  isSuperAdmin,
  isPlatformSupport,
} from '../../utils/roleIdentity';
import './sandbox-v3.css';

// Crown Jewels — locked features shown to all roles (upsell to paid plans)
const CROWN_JEWELS = [
  { key: 'analytics', labelKey: 'sandbox.nav.advancedAnalytics', icon: ChartBarIcon },
  { key: 'bulk_email', labelKey: 'sandbox.nav.bulkEmail', icon: EnvelopeIcon },
  { key: 'branding', labelKey: 'sandbox.nav.customBranding', icon: AdjustmentsHorizontalIcon },
  { key: 'api_keys', labelKey: 'sandbox.nav.apiKeys', icon: KeyIcon },
  { key: 'multi_campus', labelKey: 'sandbox.nav.multiCampus', icon: BuildingOffice2Icon },
];

/**
 * Simplified nav filter for the sandbox.
 * Mirrors the real filterNavItem/filterNavGroup logic from useSidebarNavigation
 * but assumes all feature flags are enabled and all permissions are granted
 * (since this is a sandbox showing the full product).
 */
function filterItemForSandbox(item, role) {
  // Sandbox: dashboard only visible to admin/institute_owner roles
  if (item.path === '/dashboard' && !isAdmin(role)) return false;
  // Employer-only items: hidden for non-employers
  if (item.employerOnly && !isEmployer(role)) return false;
  // Employer-hidden items: hidden for employers
  if (item.employerHidden && isEmployer(role)) return false;
  // Directory hidden for employers
  if (isEmployer(role) && item.path === '/directory') return false;
  // Alumni Giving: only alumni/admin
  if (item.path?.startsWith('/alumni-giving') && !(isAlumni(role) || isAdmin(role))) return false;
  // Student Placement portal: only student/alumni
  if (item.path?.startsWith('/placement/') && !(isStudent(role) || isAlumni(role))) return false;
  // Admin-only items — use role identity check (sandbox has no appContext)
  if (item.adminOnly && !isAdmin(role)) return false;
  // Placement-only items — use role identity check
  if (item.placementOnly && !isPlacementOfficer(role)) return false;
  // Platform-only items — sandbox doesn't include platform roles
  if (item.platformOnly && !isSuperAdmin(role)) return false;
  // Platform-support-only items
  if (item.platformSupportOnly && !isPlatformSupport(role)) return false;
  // Implementation-only
  if (item.implementationOnly && role !== 'implementation_officer') return false;
  // Customer success only
  if (item.customerSuccessOnly && role !== 'customer_success_manager') return false;
  // Account manager only
  if (item.accountManagerOnly && role !== 'account_manager') return false;
  return true;
}

function filterGroupForSandbox(group, role) {
  // Employer-only group
  if (group.employerOnly && !isEmployer(role)) return false;
  // Employer-hidden group
  if (group.employerHidden && isEmployer(role)) return false;
  // Admin-only group — use role identity check (sandbox has no appContext)
  if (group.adminOnly && !isAdmin(role)) return false;
  // Placement-only group — use role identity check
  if (group.placementOnly && !isPlacementOfficer(role)) return false;
  // Platform-only group — sandbox doesn't include platform roles
  if (group.platformOnly && !isSuperAdmin(role)) return false;
  // Platform-support-only group
  if (group.platformSupportOnly && !isPlatformSupport(role)) return false;
  // Implementation-only group
  if (group.implementationOnly && role !== 'implementation_officer') return false;
  // Customer success only group
  if (group.customerSuccessOnly && role !== 'customer_success_manager') return false;
  // Account manager only group
  if (group.accountManagerOnly && role !== 'account_manager') return false;
  // Tenant-scoped groups hidden from pure platform users (sandbox always has tenant)
  // Skip this check for sandbox — all roles see tenant-scoped items
  return true;
}

function getVisibleGroupsForRole(role) {
  return NAV_GROUPS.map((group) => {
    if (!filterGroupForSandbox(group, role)) return null;
    const visibleItems = group.items.filter((item) => filterItemForSandbox(item, role));
    if (visibleItems.length === 0) return null;
    return { ...group, items: visibleItems };
  }).filter(Boolean);
}

// Convert English label to i18n key: "Alumni Directory" → "sandbox.nav.alumniDirectory"
function labelToKey(label) {
  const camel = label
    .replace(/[^a-zA-Z0-9\s]/g, '')
    .split(/\s+/)
    .map((word, i) => i === 0 ? word.toLowerCase() : word.charAt(0).toUpperCase() + word.slice(1).toLowerCase())
    .join('');
  return `sandbox.nav.${camel}`;
}

// Translate a nav label with fallback to the original English label
function translateNavLabel(t, label) {
  const key = labelToKey(label);
  const translated = t(key, { defaultValue: label });
  return translated;
}

// Map sandbox role keys to i18n label keys
const ROLE_LABEL_KEYS = {
  institute_owner: 'sandbox.roles.instituteOwner',
  admin: 'sandbox.roles.admin',
  placement_officer: 'sandbox.roles.placementOfficer',
  alumni: 'sandbox.roles.alumni',
  student: 'sandbox.roles.student',
  employer: 'sandbox.roles.employer',
};

export default function SandboxSidebar({ activeFeature, onSelectFeature, activeRole }) {
  const { t } = useTranslation();
  const [search, setSearch] = useState('');
  const [collapsedGroups, setCollapsedGroups] = useState(() => new Set());

  const roleLabel = t(ROLE_LABEL_KEYS[activeRole] || 'sandbox.roles.alumni', { defaultValue: ROLE_LABELS[activeRole] || 'Alumni' });

  const visibleGroups = useMemo(() => {
    const groups = getVisibleGroupsForRole(activeRole);
    if (!search.trim()) return groups;
    const q = search.toLowerCase();
    return groups
      .map((group) => {
        const groupMatches = (group.label || '').toLowerCase().includes(q);
        if (groupMatches) return { ...group };
        return {
          ...group,
          items: group.items.filter(
            (item) =>
              item.label.toLowerCase().includes(q) ||
              (item.path || '').toLowerCase().includes(q)
          ),
        };
      })
      .filter((group) => group.items.length > 0);
  }, [activeRole, search]);

  const toggleGroup = (groupId) => {
    setCollapsedGroups((prev) => {
      const next = new Set(prev);
      if (next.has(groupId)) next.delete(groupId);
      else next.add(groupId);
      return next;
    });
  };

  // Map real nav paths to sandbox feature keys
  // Sub-items get specific keys so content changes when switching between them
  const pathToFeature = (path) => {
    const cleanPath = path?.split('?')[0];
    const queryString = path?.split('?')[1] || '';
    const sourceParam = queryString.match(/source=(\w+)/)?.[1];

    // Jobs sub-items: differentiate by source filter
    if (cleanPath === '/jobs' && sourceParam) return `jobs-${sourceParam}`;
    if (cleanPath === '/jobs/saved') return 'jobs-saved';
    if (cleanPath === '/jobs/alerts') return 'jobs-alerts';
    if (cleanPath === '/jobs/manage') return 'jobs-manage';

    const map = {
      '/dashboard': 'dashboard',
      '/admin-dashboard': 'dashboard',
      '/alumni-dashboard': 'dashboard',
      '/student-dashboard': 'dashboard',
      '/employer-dashboard': 'dashboard',
      '/placement-dashboard': 'dashboard',
      '/platform': 'dashboard',
      '/directory': 'directory',
      '/jobs': 'jobs',
      '/company': 'company',
      '/mentorship': 'mentorship',
      '/events': 'events',
      '/groups': 'groups',
      '/alumni-giving': 'contributions',
      '/admin/news': 'news',
      '/admin/csv': 'export',
      // Admin sub-items: differentiate so content changes
      '/admin/users': 'admin-users',
      '/admin/invites': 'admin-invites',
      '/admin/activity-logs': 'admin-activity',
      '/admin/worklist': 'admin-moderation',
      '/admin/mentor-approvals': 'admin-mentor-approvals',
      '/admin/groups': 'admin-group-moderation',
      '/admin/events/moderation': 'admin-event-moderation',
      '/admin/campaigns': 'admin-campaigns',
      '/admin/alumni-giving': 'admin-giving-reports',
      '/admin/analytics': 'admin-analytics',
      '/admin/notifications': 'admin-notifications',
      '/admin/insights': 'admin-insights',
      '/admin/verify': 'admin-data-verify',
      '/admin/data-tools': 'admin-data-tools',
      '/admin/settings': 'admin-settings',
      '/admin/email-templates': 'admin-email-templates',
      '/admin/payments': 'admin-payments',
      '/admin/reports': 'admin-content-reports',
      '/admin/breach': 'admin-breach',
      // Placement sub-items: differentiate
      '/placement-staff/companies': 'placement-companies',
      '/placement-staff/drives': 'placement-drives',
      '/placement-staff/outcomes': 'placement-outcomes',
      '/placement-staff/referrals': 'placement-referrals',
      '/placement-staff/audit-trail': 'placement-audit',
      // Platform paths → dashboard (prospect doesn't need platform ops)
      '/platform/health': 'dashboard',
      '/platform/tenants': 'dashboard',
      '/platform/tenants/new': 'dashboard',
      '/platform/packages': 'dashboard',
      '/platform/template-studio': 'dashboard',
      '/platform/users': 'dashboard',
      '/platform/feature-coverage': 'dashboard',
      '/platform/sandbox-analytics': 'dashboard',
      '/platform/access-control': 'dashboard',
      '/platform/settings': 'dashboard',
      '/support/tickets': 'dashboard',
    };
    return map[cleanPath] || 'dashboard';
  };

  const isItemActive = (item) => {
    const feature = pathToFeature(item.path);
    return activeFeature === feature;
  };

  return (
    <aside className="sandbox-sidebar" aria-label={`${roleLabel} navigation`}>
      {/* 1. Branding — mirrors v3-sidebar-header */}
      <div className="sandbox-sidebar-header">
        <div className="sandbox-brand-mark" aria-label="ForgeCircle logo">
          FC
        </div>
        <div className="sandbox-brand-text">
          <div className="sandbox-brand-name">ForgeCircle</div>
          <div className="sandbox-brand-subtitle">{roleLabel}</div>
        </div>
      </div>

      {/* 2. Module Search — mirrors v3-sidebar-search */}
      <div className="v3-sidebar-search" style={{
        margin: '14px 16px 10px',
        height: '40px',
        background: 'var(--fc-surface-soft)',
        border: '1px solid var(--fc-border)',
        borderRadius: 'var(--fc-radius-input)',
        display: 'flex',
        alignItems: 'center',
        padding: '0 12px',
        gap: '10px',
        flexShrink: 0,
      }}>
        <MagnifyingGlassIcon className="v3-search-icon" />
        <input
          type="text"
          placeholder={t('sandbox.common.searchModules')}
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="v3-search-input"
          aria-label="Search sidebar modules"
        />
      </div>

      {/* 3. Navigation scroll region — mirrors v3-sidebar-nav */}
      <nav className="sandbox-sidebar-nav" aria-label="Main navigation">
        <div className="sandbox-nav-section-title" style={{ marginTop: '0' }}>
          {t('common.explore')}
        </div>
        {visibleGroups.map((group) => {
          const isSingle = group.items.length === 1;
          const isCollapsed = collapsedGroups.has(group.id);

          if (isSingle) {
            // Single-item groups render as direct links (no expand/collapse)
            const item = group.items[0];
            const Icon = item.icon || group.icon;
            return (
              <button
                key={group.id}
                onClick={() => onSelectFeature(pathToFeature(item.path))}
                className={`sandbox-nav-item ${isItemActive(item) ? 'active bg-blue-50' : ''}`}
                data-testid={item.testId}
              >
                {Icon && <Icon className="sandbox-nav-item-icon" />}
                <span>{translateNavLabel(t, item.label)}</span>
              </button>
            );
          }

          // Multi-item groups render as expandable accordions
          const GroupIcon = group.icon;
          return (
            <div key={group.id} className="sandbox-nav-section">
              <button
                onClick={() => toggleGroup(group.id)}
                className="sandbox-nav-section-header"
                aria-expanded={!isCollapsed}
              >
                {GroupIcon && <GroupIcon className="sandbox-nav-item-icon" />}
                <span className="sandbox-section-title-text">{translateNavLabel(t, group.label)}</span>
                <ChevronDownIcon
                  className="sandbox-chevron"
                  style={{
                    width: '16px',
                    height: '16px',
                    transition: 'transform 0.2s ease',
                    transform: isCollapsed ? 'rotate(-90deg)' : 'rotate(0deg)',
                  }}
                />
              </button>
              {!isCollapsed && (
                <div className="sandbox-nav-children">
                  {group.items.map((item) => {
                    const ItemIcon = item.icon;
                    return (
                      <button
                        key={item.path}
                        onClick={() => onSelectFeature(pathToFeature(item.path))}
                        className={`sandbox-nav-item sandbox-nav-child ${isItemActive(item) ? 'active bg-blue-50' : ''}`}
                        data-testid={item.testId}
                      >
                        {ItemIcon && <ItemIcon className="sandbox-nav-item-icon" />}
                        <span>{translateNavLabel(t, item.label)}</span>
                      </button>
                    );
                  })}
                </div>
              )}
            </div>
          );
        })}

        {/* Crown Jewels — locked features (upsell) */}
        <div className="sandbox-nav-section-title" style={{ marginTop: '16px' }}>
          {t('sandbox.nav.crownJewels')}
        </div>
        {CROWN_JEWELS.map((jewel) => {
          const Icon = jewel.icon;
          return (
            <div
              key={jewel.key}
              className="sandbox-nav-item sandbox-nav-item-locked cursor-not-allowed"
              title={t('sandbox.nav.availableInPaid')}
            >
              <Icon className="sandbox-nav-item-icon" />
              <span>{t(jewel.labelKey)}</span>
              <span style={{ marginLeft: 'auto' }}>🔒</span>
            </div>
          );
        })}
        <div className="sandbox-nav-section-title" style={{ fontSize: '11px', color: 'var(--fc-text-light)', marginTop: '8px' }}>
          {t('sandbox.nav.availableInPaid')}
        </div>
      </nav>
    </aside>
  );
}
