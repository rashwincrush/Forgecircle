import React, { useState, useCallback, useEffect, useRef } from 'react';
import { Link } from 'react-router-dom';
import {
  XMarkIcon,
  ChevronDoubleLeftIcon,
  ChevronDoubleRightIcon,
  ArrowRightOnRectangleIcon,
  ShieldCheckIcon,
} from '@heroicons/react/24/outline';
import { useAuth } from '../../contexts/AuthContext';
import { useMobileNav } from './MobileNavContext';
import {
  useSidebarNavigation,
  readCollapsedPreference,
  writeCollapsedPreference,
} from '../../hooks/useSidebarNavigation';
import { trapFocus } from '../../utils/a11y';
import CollapsedSidebarNav from './CollapsedSidebarNav';
import '../Auth/authV2.css';
import '../../styles/floating-sidebar.css';

const Navigation = () => {
  const { signOut } = useAuth();
  const { open, setOpen } = useMobileNav();
  const { visibleGroups, activeGroupId, isActive, roleLabel, role } = useSidebarNavigation();
  const isSuperAdmin = role === 'super_admin';

  // Collapsible sidebar state — persisted to localStorage
  const [isCollapsed, setIsCollapsed] = useState(() => readCollapsedPreference());

  // Mobile nav overlay ref for focus trap
  const mobileNavRef = useRef(null);

  // Focus trap for mobile nav overlay
  useEffect(() => {
    if (open && mobileNavRef.current) {
      const cleanup = trapFocus(mobileNavRef.current);
      return cleanup;
    }
  }, [open]);

  // Track which groups are expanded (expanded mode only).
  // Auto-expand the group containing the active route on first render.
  const [expandedGroups, setExpandedGroups] = useState(() => {
    for (const group of visibleGroups) {
      for (const item of group.items) {
        if (isActive(item.path)) {
          return { [group.id]: true };
        }
      }
    }
    return { home: true };
  });

  const toggleCollapse = useCallback(() => {
    setIsCollapsed((prev) => {
      const next = !prev;
      writeCollapsedPreference(next);
      return next;
    });
  }, []);

  const toggleGroup = useCallback((groupId) => {
    setExpandedGroups((prev) => ({
      ...prev,
      [groupId]: !prev[groupId],
    }));
  }, []);

  const handleLogout = useCallback(async () => {
    try {
      await signOut();
    } catch (error) {
      // Error signing out — silently fail
    }
  }, [signOut]);

  return (
    <>
      {/* ─── Desktop Sidebar ─── */}
      <aside
        aria-label="Sidebar"
        className={`app-v2-sidebar ${isCollapsed ? 'collapsed' : ''} ${open ? 'mobile-open' : ''} ${isSuperAdmin ? 'super-admin-mode' : ''}`}
      >
        {/* Header: Logo + Name + Tagline */}
        <div className="app-v2-sidebar-header">
          <div className="app-v2-sidebar-logo">FC</div>
          {!isCollapsed && (
            <div>
              <div className="app-v2-sidebar-name">ForgeCircle</div>
              <div className="app-v2-sidebar-tagline">Professional workspace</div>
            </div>
          )}
        </div>

        {/* Search bar removed per navigation law:
            Sidebar = durable modules only.
            Search is a page-body action, not a sidebar element. */}

        {/* Collapse Toggle */}
        <div style={{ display: 'flex', justifyContent: isCollapsed ? 'center' : 'flex-end', padding: isCollapsed ? '4px 0' : '4px 12px' }}>
          <button
            type="button"
            onClick={toggleCollapse}
            aria-label={isCollapsed ? 'Expand sidebar' : 'Collapse sidebar'}
            aria-expanded={!isCollapsed}
            title={isCollapsed ? 'Expand sidebar' : 'Collapse sidebar'}
            className="app-v2-collapse-btn"
          >
            {isCollapsed ? (
              <ChevronDoubleRightIcon width={16} height={16} />
            ) : (
              <ChevronDoubleLeftIcon width={16} height={16} />
            )}
          </button>
        </div>

        {/* Navigation: collapsed rail OR expanded groups */}
        {isCollapsed ? (
          <CollapsedSidebarNav
            visibleGroups={visibleGroups}
            activeGroupId={activeGroupId}
            isActive={isActive}
            onLogout={handleLogout}
          />
        ) : (
          <nav aria-label="Main navigation" data-testid="desktop-main-nav" className="app-v2-sidebar-nav">
            {visibleGroups.map((group, groupIndex) => {
              const GroupIcon = group.icon;
              const isGroupActive = group.id === activeGroupId;

              // P1-6: Section divider — insert a labeled divider before the first admin hub
              const isFirstAdminHub = group.adminOnly && (groupIndex === 0 || !visibleGroups[groupIndex - 1]?.adminOnly);
              const divider = isFirstAdminHub ? (
                <div key="nav-divider-admin" className="app-v2-nav-section-divider" role="separator" aria-label="Administration">
                  <span className="app-v2-nav-section-divider-label">Administration</span>
                </div>
              ) : null;

              // ─── Single-item group: render as direct link (no expand/collapse) ───
              if (group.items.length === 1) {
                const item = group.items[0];
                const Icon = item.icon;
                const active = isActive(item.path);
                return (
                  <React.Fragment key={group.id}>
                    {divider}
                    <div className={`app-v2-nav-group ${group.superAdminOnly ? 'super-admin-group' : ''}`}>
                      <Link
                        to={item.path}
                        data-testid={item.testId}
                        aria-current={active ? 'page' : undefined}
                        className={`app-v2-nav-direct-link ${active ? 'active' : ''} ${item.danger ? 'nav-item-danger' : ''}`}
                      >
                        <Icon className="app-v2-nav-item-icon" />
                        <span className="app-v2-nav-group-label">{group.label}</span>
                        {item.superAdminOnly && (
                          <ShieldCheckIcon className="nav-item-shield" aria-label="Super Admin only" />
                        )}
                      </Link>
                    </div>
                  </React.Fragment>
                );
              }

              // ─── Multi-item group: render as expandable accordion ───
              const isExpanded = expandedGroups[group.id] || group.id === activeGroupId;

              return (
                <React.Fragment key={group.id}>
                  {divider}
                  <div className={`app-v2-nav-group ${group.superAdminOnly ? 'super-admin-group' : ''}`}>
                    <div
                      className={`app-v2-nav-group-header ${isGroupActive ? 'active' : ''}`}
                      onClick={() => toggleGroup(group.id)}
                      role="button"
                      tabIndex={0}
                      aria-expanded={isExpanded}
                      onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); toggleGroup(group.id); } }}
                    >
                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <GroupIcon className="app-v2-nav-item-icon" />
                        {/* FC-UI-10R: If group has a path, render label as a Link to the default destination */}
                        {group.path ? (
                          <Link
                            to={group.path}
                            onClick={(e) => e.stopPropagation()}
                            className="app-v2-nav-group-label"
                            data-testid={`nav-group-${group.id}`}
                          >
                            {group.label}
                          </Link>
                        ) : (
                          <span className="app-v2-nav-group-label">{group.label}</span>
                        )}
                        {group.superAdminOnly && (
                          <ShieldCheckIcon className="nav-group-shield" aria-label="Super Admin only" />
                        )}
                      </div>
                      {/* P1-5: Show visible item count (group.items already filtered upstream) */}
                      <span className="app-v2-nav-group-count">{group.items.length}</span>
                    </div>

                    {isExpanded && (
                      <div className="app-v2-nav-items">
                        {group.items.map((item) => {
                          const Icon = item.icon;
                          const active = isActive(item.path);
                          return (
                            <Link
                              key={item.path}
                              to={item.path}
                              data-testid={item.testId}
                              aria-current={active ? 'page' : undefined}
                              className={`app-v2-nav-item ${active ? 'active' : ''} ${item.danger ? 'nav-item-danger' : ''}`}
                            >
                              <Icon className="app-v2-nav-item-icon" />
                              <span>{item.label}</span>
                              {item.superAdminOnly && (
                                <ShieldCheckIcon className="nav-item-shield" aria-label="Super Admin only" />
                              )}
                            </Link>
                          );
                        })}
                      </div>
                    )}
                  </div>
                </React.Fragment>
              );
            })}
          </nav>
        )}

        {/* Role Card (expanded only) */}
        {!isCollapsed && (
          <div className={`app-v2-role-card ${isSuperAdmin ? 'super-admin-role-card' : ''}`} title="Your current role">
            <div className="app-v2-role-card-label">Selected role</div>
            <div className="app-v2-role-card-value">
              {isSuperAdmin && <ShieldCheckIcon className="super-admin-shield" aria-hidden="true" />}
              {roleLabel}
            </div>
          </div>
        )}

        {/* Logout (expanded only — collapsed uses CollapsedSidebarNav logout) */}
        {!isCollapsed && (
          <div style={{ padding: '8px 16px', flexShrink: 0 }}>
            <button
              onClick={handleLogout}
              data-testid="desktop-logout-button"
              className="app-v2-nav-item"
              style={{ width: '100%', justifyContent: 'flex-start' }}
            >
              <ArrowRightOnRectangleIcon className="app-v2-nav-item-icon" />
              <span>Logout</span>
            </button>
          </div>
        )}
      </aside>

      {/* ─── Mobile Nav Overlay ─── */}
      <div
        id="mobile-nav"
        role="dialog"
        aria-modal="true"
        aria-hidden={!open}
        className={`fixed inset-0 z-50 md:hidden ${open ? '' : 'pointer-events-none'}`}
      >
        <div
          className={`absolute inset-0 bg-black/40 backdrop-blur-sm transition-opacity ${open ? 'opacity-100' : 'opacity-0'}`}
          onClick={() => setOpen(false)}
        />
        <div
          ref={mobileNavRef}
          tabIndex={-1}
          className={`absolute left-0 top-0 h-full w-80 max-w-[85%] bg-[var(--fc-sidebar)] shadow-xl transform transition-transform ${open ? 'translate-x-0' : '-translate-x-full'}`}
        >
          <div className="h-14 flex items-center justify-between px-3 border-b border-[var(--fc-sidebar-hover)]">
            <span className="font-semibold text-white">Menu</span>
            <button aria-label="Close menu" className="p-2.5 rounded-md hover:bg-[var(--fc-sidebar-hover)] text-white min-h-[44px] min-w-[44px] flex items-center justify-center" onClick={() => setOpen(false)}>
              <XMarkIcon className="h-6 w-6" />
            </button>
          </div>
          <nav aria-label="Main navigation" data-testid="mobile-main-nav" className="flex-1 overflow-y-auto p-3">
            {visibleGroups.map((group, groupIndex) => {
              const GroupIcon = group.icon;

              // P1-6: Section divider for admin section
              const isFirstAdminHub = group.adminOnly && (groupIndex === 0 || !visibleGroups[groupIndex - 1]?.adminOnly);
              const divider = isFirstAdminHub ? (
                <div key="mobile-nav-divider-admin" className="app-v2-nav-section-divider" role="separator" aria-label="Administration">
                  <span className="app-v2-nav-section-divider-label">Administration</span>
                </div>
              ) : null;

              // ─── Single-item group: direct link ───
              if (group.items.length === 1) {
                const item = group.items[0];
                const Icon = item.icon;
                const active = isActive(item.path);
                return (
                  <React.Fragment key={group.id}>
                    {divider}
                    <div className={`app-v2-nav-group ${group.superAdminOnly ? 'super-admin-group' : ''}`}>
                      <Link
                        to={item.path}
                        data-testid={item.testId}
                        onClick={() => setOpen(false)}
                        aria-current={active ? 'page' : undefined}
                        className={`app-v2-nav-direct-link ${active ? 'active' : ''} ${item.danger ? 'nav-item-danger' : ''}`}
                      >
                        <Icon className="app-v2-nav-item-icon" />
                        <span className="app-v2-nav-group-label">{group.label}</span>
                        {item.superAdminOnly && (
                          <ShieldCheckIcon className="nav-item-shield" aria-label="Super Admin only" />
                        )}
                      </Link>
                    </div>
                  </React.Fragment>
                );
              }

              // ─── Multi-item group: expandable accordion ───
              const isExpanded = expandedGroups[group.id] || group.id === activeGroupId;
              return (
                <React.Fragment key={group.id}>
                  {divider}
                  <div className={`app-v2-nav-group ${group.superAdminOnly ? 'super-admin-group' : ''}`}>
                    <div
                      className={`app-v2-nav-group-header ${group.id === activeGroupId ? 'active' : ''}`}
                      onClick={() => toggleGroup(group.id)}
                      role="button"
                      tabIndex={0}
                      aria-expanded={isExpanded}
                      onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); toggleGroup(group.id); } }}
                    >
                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <GroupIcon className="app-v2-nav-item-icon" />
                        <span className="app-v2-nav-group-label">{group.label}</span>
                        {group.superAdminOnly && (
                          <ShieldCheckIcon className="nav-group-shield" aria-label="Super Admin only" />
                        )}
                      </div>
                      <span className="app-v2-nav-group-count">{group.items.length}</span>
                    </div>
                    {isExpanded && (
                      <div className="app-v2-nav-items">
                        {group.items.map((item) => {
                          const Icon = item.icon;
                          const active = isActive(item.path);
                          return (
                            <Link
                              key={item.path}
                              to={item.path}
                              data-testid={item.testId}
                              onClick={() => setOpen(false)}
                              aria-current={active ? 'page' : undefined}
                              className={`app-v2-nav-item ${active ? 'active' : ''} ${item.danger ? 'nav-item-danger' : ''}`}
                            >
                              <Icon className="app-v2-nav-item-icon" />
                              <span>{item.label}</span>
                              {item.superAdminOnly && (
                                <ShieldCheckIcon className="nav-item-shield" aria-label="Super Admin only" />
                              )}
                            </Link>
                          );
                        })}
                      </div>
                    )}
                  </div>
                </React.Fragment>
              );
            })}
          </nav>
          <div className="p-4 border-t border-[var(--fc-sidebar-hover)]">
            <button
              onClick={() => { setOpen(false); handleLogout(); }}
              data-testid="mobile-logout-button"
              className="app-v2-nav-item"
              style={{ width: '100%' }}
            >
              <ArrowRightOnRectangleIcon className="app-v2-nav-item-icon" />
              <span>Logout</span>
            </button>
          </div>
        </div>
      </div>
    </>
  );
};

export default Navigation;
