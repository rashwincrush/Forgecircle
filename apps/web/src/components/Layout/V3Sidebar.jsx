import React, { useState, useMemo } from 'react';
import { Link } from 'react-router-dom';
import {
  MagnifyingGlassIcon,
  ArrowRightOnRectangleIcon,
  ShieldCheckIcon,
} from '@heroicons/react/24/outline';
import { useAuth } from '../../contexts/AuthContext';
import { useSidebarNavigation } from '../../hooks/useSidebarNavigation';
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
 *   5. Logout
 */
export default function V3Sidebar() {
  const { signOut } = useAuth();
  const { visibleGroups, activeGroupId, isActive, role } = useSidebarNavigation();
  const [search, setSearch] = useState('');

  const subtitle = useMemo(() => {
    if (role === 'super_admin') return 'Institution Admin';
    if (role === 'admin') return 'Administration';
    if (role === 'placement_officer') return 'Placement Officer';
    if (role === 'employer') return 'Employer';
    if (role === 'student') return 'Student';
    return 'Alumni';
  }, [role]);

  const filteredGroups = useMemo(() => {
    if (!search.trim()) return visibleGroups;
    const q = search.toLowerCase();
    return visibleGroups
      .map((group) => {
        const groupMatches = (group.label || '').toLowerCase().includes(q);
        if (groupMatches) {
          // Group label matches — show all items in this group
          return { ...group };
        }
        // Filter items by label or path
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
    <aside className="v3-sidebar" aria-label="Sidebar">
      {/* 1. Branding */}
      <div className="v3-sidebar-header">
        <div className="v3-brand-mark">FC</div>
        <div className="v3-brand-text">
          <div className="v3-brand-name">ForgeCircle</div>
          <div className="v3-brand-subtitle">{subtitle}</div>
        </div>
      </div>

      {/* 2. Module search */}
      <div className="v3-sidebar-search">
        <MagnifyingGlassIcon className="v3-search-icon" />
        <input
          type="text"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search modules..."
          aria-label="Search modules"
          className="v3-search-input"
        />
      </div>

      {/* 3. Navigation scroll region */}
      <nav className="v3-sidebar-nav" aria-label="Main navigation">
        {filteredGroups.map((group) => {
          const GroupIcon = group.icon;
          const isGroupActive = group.id === activeGroupId;
          const count = group.items.length;

          return (
            <div key={group.id} className="v3-nav-section">
              <div
                className={`v3-nav-section-header ${isGroupActive ? 'active' : ''}`}
              >
                <div className="v3-section-title-row">
                  <GroupIcon className="v3-section-icon" />
                  <span className="v3-section-label">{group.label}</span>
                  {group.superAdminOnly && (
                    <ShieldCheckIcon className="v3-section-shield" aria-label="Super Admin only" />
                  )}
                </div>
                <span className="v3-section-count">{count}</span>
              </div>

              <div className="v3-nav-items">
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
            </div>
          );
        })}
      </nav>

      {/* 4. Divider + 5. Logout */}
      <div className="v3-sidebar-footer">
        <button
          type="button"
          onClick={handleLogout}
          data-testid="desktop-logout-button"
          className="v3-logout-btn"
        >
          <ArrowRightOnRectangleIcon className="v3-nav-item-icon" />
          <span>Logout</span>
        </button>
      </div>
    </aside>
  );
}
