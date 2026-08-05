import React, { useState, useMemo, useEffect, useRef, useCallback } from 'react';
import { Link, useLocation } from 'react-router-dom';
import {
  MagnifyingGlassIcon,
  ArrowRightOnRectangleIcon,
  ShieldCheckIcon,
  ChevronDoubleLeftIcon,
  ChevronDoubleRightIcon,
  ChevronDownIcon,
} from '@heroicons/react/24/outline';
import { useAuth } from '../../contexts/AuthContext';
import { useTenant } from '../../contexts/TenantContext';
import { useSidebarNavigation } from '../../hooks/useSidebarNavigation';
import { useMobileNav } from './MobileNavContext';
import { SIDEBAR_COLLAPSE_KEY } from '../../navigation/sidebarNav';
import { ROLE_LABELS, PLATFORM_ROLES } from '../../utils/roleLabels';
import './v3-sidebar.css';

/**
 * V3Sidebar — Floating sidebar for the V3 dashboard shell.
 *
 * Reuses the existing sidebarNav.js configuration and useSidebarNavigation
 * filtering so role, permission, and feature-flag behaviour is preserved.
 *
 * Structure:
 *   1. Branding (logo + product name + role subtitle)
 *   2. Module search
 *   3. Navigation scroll region
 *   4. Divider
 *   5. Collapse toggle + Logout
 *
 * Features:
 *   - Collapse/expand to icon rail (persisted via localStorage)
 *   - Mobile drawer mode (controlled by MobileNavContext)
 */
export default function V3Sidebar() {
  const { signOut, userRole } = useAuth();
  const { tenant, resolutionState } = useTenant();
  const { visibleGroups, activeGroupId, isActive, role } = useSidebarNavigation();

  // Platform roles legitimately have no tenant — show "Platform" as the brand name.
  // Tenant roles with resolution issues show an error indicator.
  const isPlatformRole = PLATFORM_ROLES.includes(userRole);
  const tenantDisplayName = useMemo(() => {
    if (isPlatformRole) return 'ForgeCircle';
    if (resolutionState === 'no_membership') return 'No Institution';
    if (resolutionState === 'error') return 'Institution Error';
    return tenant?.name || 'ForgeCircle';
  }, [isPlatformRole, resolutionState, tenant?.name]);

  const tenantBrandInitials = useMemo(() => {
    if (isPlatformRole) return 'FC';
    if (resolutionState === 'no_membership') return '—';
    if (resolutionState === 'error') return '!';
    return (tenant?.name || 'FC').slice(0, 2).toUpperCase();
  }, [isPlatformRole, resolutionState, tenant?.name]);
  const [search, setSearch] = useState('');
  // Groups start open so existing role workflows remain visible, but each
  // multi-item group can be collapsed independently for a shorter sidebar.
  const [collapsedGroups, setCollapsedGroups] = useState(() => new Set());
  const { open: isMobileOpen, setOpen: setMobileOpen } = useMobileNav();
  const location = useLocation();
  const asideRef = useRef(null);

  // Collapse state — persisted to localStorage
  const [collapsed, setCollapsed] = useState(() => {
    try {
      return localStorage.getItem(SIDEBAR_COLLAPSE_KEY) === 'true';
    } catch {
      return false;
    }
  });

  // Close mobile drawer on route change
  useEffect(() => {
    setMobileOpen(false);
  }, [location.pathname, setMobileOpen]);

  const toggleCollapsed = () => {
    setCollapsed(prev => {
      const next = !prev;
      try { localStorage.setItem(SIDEBAR_COLLAPSE_KEY, String(next)); } catch { /* ignore */ }
      return next;
    });
  };

  // ─── FC-007 P2 fix: Focus trap when mobile drawer is open ───
  useEffect(() => {
    if (!isMobileOpen) return;
    const aside = asideRef.current;
    if (!aside) return;

    // Focus the first focusable element when drawer opens
    const focusables = aside.querySelectorAll(
      'a[href], button:not([disabled]), input:not([disabled]), [tabindex]:not([tabindex="-1"])'
    );
    if (focusables.length > 0) {
      setTimeout(() => focusables[0].focus(), 50);
    }

    const handleTabKey = (e) => {
      if (e.key !== 'Tab') return;
      const focusableEls = aside.querySelectorAll(
        'a[href], button:not([disabled]), input:not([disabled]), [tabindex]:not([tabindex="-1"])'
      );
      if (!focusableEls.length) return;
      const firstEl = focusableEls[0];
      const lastEl = focusableEls[focusableEls.length - 1];
      if (e.shiftKey && document.activeElement === firstEl) {
        e.preventDefault();
        lastEl.focus();
      } else if (!e.shiftKey && document.activeElement === lastEl) {
        e.preventDefault();
        firstEl.focus();
      }
    };

    const handleEscapeKey = (e) => {
      if (e.key === 'Escape') {
        setMobileOpen(false);
      }
    };

    document.addEventListener('keydown', handleTabKey);
    document.addEventListener('keydown', handleEscapeKey);
    return () => {
      document.removeEventListener('keydown', handleTabKey);
      document.removeEventListener('keydown', handleEscapeKey);
    };
  }, [isMobileOpen, setMobileOpen]);

  // ─── FC-007 P3 fix: Keyboard arrow navigation within sidebar ───
  const handleSidebarKeyDown = useCallback((e) => {
    const aside = asideRef.current;
    if (!aside) return;
    // Get all focusable elements — hidden elements are not rendered (React conditional),
    // so we don't need offsetParent filtering (which JSDOM doesn't support anyway)
    const focusableEls = Array.from(
      aside.querySelectorAll('a[href], button:not([disabled]), input:not([disabled])')
    );
    if (focusableEls.length === 0) return;
    const currentIndex = focusableEls.indexOf(document.activeElement);
    if (currentIndex === -1) return;

    if (e.key === 'ArrowDown') {
      e.preventDefault();
      const nextIndex = (currentIndex + 1) % focusableEls.length;
      focusableEls[nextIndex].focus();
    } else if (e.key === 'ArrowUp') {
      e.preventDefault();
      const prevIndex = (currentIndex - 1 + focusableEls.length) % focusableEls.length;
      focusableEls[prevIndex].focus();
    } else if (e.key === 'Home') {
      e.preventDefault();
      focusableEls[0].focus();
    } else if (e.key === 'End') {
      e.preventDefault();
      focusableEls[focusableEls.length - 1].focus();
    }
  }, []);

  // ─── FC-007 P3 fix: Keyboard shortcut to toggle collapse (Ctrl+B) ───
  useEffect(() => {
    const handleCtrlB = (e) => {
      // Only fire when not typing in an input/textarea
      const tag = document.activeElement?.tagName;
      if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT') return;
      if ((e.ctrlKey || e.metaKey) && e.key === 'b') {
        e.preventDefault();
        toggleCollapsed();
      }
    };
    document.addEventListener('keydown', handleCtrlB);
    return () => document.removeEventListener('keydown', handleCtrlB);
  }, []);

  const subtitle = useMemo(() => ROLE_LABELS[role] || 'Alumni', [role]);

  const filteredGroups = useMemo(() => {
    if (!search.trim()) return visibleGroups;
    const q = search.toLowerCase();
    return visibleGroups
      .map((group) => {
        const groupMatches = (group.label || '').toLowerCase().includes(q);
        if (groupMatches) {
          return { ...group };
        }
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
  }, [visibleGroups, search]);

  const handleLogout = async () => {
    try {
      await signOut();
    } catch (error) {
      // Silently fail
    }
  };

  return (
    <>
      {/* Mobile overlay */}
      {isMobileOpen && (
        <div
          className="v3-sidebar-overlay"
          data-testid="sidebar-mobile-overlay"
          onClick={() => setMobileOpen(false)}
          aria-hidden="true"
        />
      )}

      <aside
        ref={asideRef}
        id="mobile-nav"
        onKeyDown={handleSidebarKeyDown}
        className={`v3-sidebar ${collapsed ? 'collapsed' : ''} ${isMobileOpen ? 'mobile-open' : ''}`}
        aria-label={`${subtitle} navigation`}
      >
        {/* 1. Branding */}
        <div className="v3-sidebar-header">
          <div
            className="v3-brand-mark"
            aria-label={`${tenantDisplayName} logo`}
            style={{ fontSize: tenantDisplayName.length > 1 ? '12px' : '16px' }}
          >
            {tenant?.logo_url && resolutionState === 'resolved' ? (
              <img
                src={tenant.logo_url}
                alt={`${tenantDisplayName} logo`}
                className="v3-brand-logo"
                style={{ width: '100%', height: '100%', objectFit: 'cover', borderRadius: 'inherit' }}
              />
            ) : (
              tenantBrandInitials
            )}
          </div>
          <div className="v3-brand-text">
            <div
              className="v3-brand-name"
              style={resolutionState === 'error' || resolutionState === 'no_membership' ? { color: '#0f172a' } : undefined}
              title={resolutionState === 'error' ? 'Could not load your institution' : resolutionState === 'no_membership' ? 'You have no institution membership' : undefined}
            >
              {tenantDisplayName}
            </div>
            <div className="v3-brand-subtitle">{subtitle}</div>
          </div>
        </div>

        {/* 2. Module search (hidden when collapsed) */}
        {!collapsed && (
          <div className="v3-sidebar-search">
            <MagnifyingGlassIcon className="v3-search-icon" />
            <input
              type="text"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search navigation..."
              aria-label="Search navigation"
              className="v3-search-input"
            />
          </div>
        )}

        {/* 3. Navigation scroll region */}
        <nav className="v3-sidebar-nav" aria-label="Main navigation">
          {filteredGroups.map((group) => {
            const GroupIcon = group.icon;
            const isGroupActive = group.id === activeGroupId;
            const count = group.items.length;

            // Single-item groups: render as a direct link (no group header + nested item).
            // This prevents visual duplication where the group label and item label
            // both render with the same icon (e.g. "Home" + "Dashboard", "Directory" + "Alumni Directory").
            if (count === 1) {
              const item = group.items[0];
              const Icon = item.icon;
              const active = isActive(item.path);
              return (
                <div key={group.id} className="v3-nav-section v3-nav-section-single">
                  {!collapsed && (
                    <Link
                      to={item.path}
                      data-testid={item.testId}
                      aria-current={active ? 'page' : undefined}
                      className={`v3-nav-item v3-nav-item-direct ${active ? 'active' : ''} ${item.danger ? 'danger' : ''}`}
                      onClick={() => setMobileOpen(false)}
                    >
                      <Icon className="v3-nav-item-icon" />
                      <span>{item.label}</span>
                      {item.superAdminOnly && (
                        <ShieldCheckIcon className="v3-item-shield" aria-label="Super Admin only" />
                      )}
                    </Link>
                  )}
                  {collapsed && (
                    <Link
                      to={item.path}
                      data-testid={item.testId}
                      aria-current={active ? 'page' : undefined}
                      title={item.label}
                      className={`v3-nav-item-icon-only ${active ? 'active' : ''} ${item.danger ? 'danger' : ''}`}
                      onClick={() => setMobileOpen(false)}
                    >
                      <Icon className="v3-nav-item-icon" />
                    </Link>
                  )}
                </div>
              );
            }

            // Multi-item groups: render group header + nested items (expandable)
            const groupCollapsed = collapsedGroups.has(group.id);
            const toggleGroup = () => {
              if (collapsed) {
                setCollapsed(false);
                return;
              }
              setCollapsedGroups((current) => {
                const next = new Set(current);
                if (next.has(group.id)) next.delete(group.id);
                else next.add(group.id);
                return next;
              });
            };
            const groupTitle = (
              <div className="v3-section-title-row">
                <GroupIcon className="v3-section-icon" />
                {!collapsed && <span className="v3-section-label">{group.label}</span>}
                {group.superAdminOnly && !collapsed && (
                  <ShieldCheckIcon className="v3-section-shield" aria-label="Super Admin only" />
                )}
              </div>
            );
            const groupControls = !collapsed && (
              <button
                type="button"
                className="v3-section-toggle"
                aria-label={`${groupCollapsed ? 'Expand' : 'Collapse'} ${group.label}`}
                aria-expanded={!groupCollapsed}
                aria-controls={`sidebar-group-${group.id}`}
                onClick={(event) => {
                  event.stopPropagation();
                  toggleGroup();
                }}
              >
                <span className="v3-section-count">{count}</span>
                <ChevronDownIcon className={`v3-section-chevron ${groupCollapsed ? 'collapsed' : ''}`} aria-hidden="true" />
              </button>
            );
            return (
              <div key={group.id} className="v3-nav-section">
                <div className={`v3-nav-section-header ${isGroupActive ? 'active' : ''}`}>
                {group.path ? (
                  <Link
                    to={group.path}
                    className="v3-section-title-link"
                    title={collapsed ? group.label : undefined}
                    onClick={() => setMobileOpen(false)}
                  >
                    {groupTitle}
                  </Link>
                ) : (
                  <button
                    type="button"
                    className="v3-section-title-button"
                    title={collapsed ? group.label : undefined}
                    onClick={toggleGroup}
                  >
                    {groupTitle}
                  </button>
                )}
                {groupControls}
                </div>

                {!collapsed && !groupCollapsed && (
                  <div id={`sidebar-group-${group.id}`} className="v3-nav-items">
                    {group.items.map((item) => {
                      const Icon = item.icon;
                      const active = isActive(item.path);
                      return (
                        <Link
                          key={item.path}
                          to={item.path}
                          data-testid={item.testId}
                          aria-current={active ? 'page' : undefined}
                          className={`v3-nav-item ${active ? 'active' : ''} ${item.danger ? 'danger' : ''}`}
                          onClick={() => setMobileOpen(false)}
                        >
                          <Icon className="v3-nav-item-icon" />
                          <span>{item.label}</span>
                          {item.superAdminOnly && (
                            <ShieldCheckIcon className="v3-item-shield" aria-label="Super Admin only" />
                          )}
                        </Link>
                      );
                    })}
                  </div>
                )}

                {/* Collapsed: render icon-only links */}
                {collapsed && (
                  <div className="v3-nav-items-collapsed">
                    {group.items.map((item) => {
                      const Icon = item.icon;
                      const active = isActive(item.path);
                      return (
                        <Link
                          key={item.path}
                          to={item.path}
                          data-testid={item.testId}
                          aria-current={active ? 'page' : undefined}
                          title={item.label}
                          className={`v3-nav-item-icon-only ${active ? 'active' : ''} ${item.danger ? 'danger' : ''}`}
                          onClick={() => setMobileOpen(false)}
                        >
                          <Icon className="v3-nav-item-icon" />
                        </Link>
                      );
                    })}
                  </div>
                )}
              </div>
            );
          })}
        </nav>

        {/* 4. Divider + 5. Collapse toggle + Logout */}
        <div className="v3-sidebar-footer">
          <button
            type="button"
            onClick={toggleCollapsed}
            data-testid="sidebar-collapse-toggle"
            aria-label={collapsed ? 'Expand sidebar' : 'Collapse sidebar'}
            className="v3-collapse-btn"
          >
            {collapsed
              ? <ChevronDoubleRightIcon className="v3-nav-item-icon" />
              : <ChevronDoubleLeftIcon className="v3-nav-item-icon" />}
            {!collapsed && <span>Collapse</span>}
          </button>
          <button
            type="button"
            onClick={handleLogout}
            data-testid="desktop-logout-button"
            title={collapsed ? 'Logout' : undefined}
            className="v3-logout-btn"
          >
            <ArrowRightOnRectangleIcon className="v3-nav-item-icon" />
            {!collapsed && <span>Logout</span>}
          </button>
        </div>
      </aside>
    </>
  );
}
