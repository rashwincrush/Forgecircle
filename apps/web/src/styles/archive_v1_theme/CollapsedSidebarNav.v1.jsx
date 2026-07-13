/**
 * CollapsedSidebarNav.jsx — Compact icon rail for the collapsed sidebar state.
 *
 * Renders one icon button per visible parent module. Parent modules with
 * multiple children open a Radix Popover flyout to the right of the rail
 * showing the permission-filtered child links. Leaf modules (single item)
 * navigate directly on click.
 *
 * Uses the SAME `visibleGroups` from useSidebarNavigation — no duplicate
 * navigation system. Role/permission/feature-flag filtering is already
 * applied upstream.
 *
 * Accessibility:
 * - Tab focusable icon buttons
 * - Enter/Space opens flyout (parent) or navigates (leaf)
 * - Escape closes flyout (Radix Popover handles this natively)
 * - aria-expanded on parent triggers
 * - aria-haspopup="menu" on parent triggers
 * - aria-current="page" on active child links
 * - Radix Tooltip provides hover/focus labels
 */

import React, { useState, useCallback } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import * as Popover from '@radix-ui/react-popover';
import * as Tooltip from '@radix-ui/react-tooltip';
import { ArrowRightOnRectangleIcon, ShieldCheckIcon } from '@heroicons/react/24/outline';

const CollapsedSidebarNav = ({ visibleGroups, activeGroupId, isActive, onLogout }) => {
  const navigate = useNavigate();
  const [openGroupId, setOpenGroupId] = useState(null);

  const handleGroupClick = useCallback(
    (group) => {
      // Leaf group (single item) → navigate directly
      if (group.items.length === 1) {
        navigate(group.items[0].path);
        return;
      }
      // FC-UI-10R: Parent group with path → navigate to default destination AND open flyout
      if (group.path) {
        navigate(group.path);
      }
      // Parent group → toggle flyout
      setOpenGroupId((prev) => (prev === group.id ? null : group.id));
    },
    [navigate]
  );

  const handleChildNavigate = useCallback(() => {
    setOpenGroupId(null);
  }, []);

  return (
    <Tooltip.Provider delayDuration={300}>
      <nav
        aria-label="Main navigation (collapsed)"
        data-testid="collapsed-main-nav"
        className="app-v2-collapsed-nav"
      >
        {visibleGroups.map((group) => {
          const GroupIcon = group.icon;
          const isGroupActive = group.id === activeGroupId;
          const isFlyoutOpen = openGroupId === group.id;
          const hasMultipleItems = group.items.length > 1;

          // Leaf module: single link with tooltip
          if (!hasMultipleItems) {
            const item = group.items[0];
            const Icon = item.icon;
            const active = isActive(item.path);
            return (
              <Tooltip.Root key={group.id}>
                <Tooltip.Trigger asChild>
                  <Link
                    to={item.path}
                    data-testid={`collapsed-nav-${group.id}`}
                    aria-label={item.label}
                    aria-current={active ? 'page' : undefined}
                    className={`app-v2-collapsed-icon-btn ${active ? 'active' : ''} ${item.superAdminOnly ? 'collapsed-super-admin' : ''}`}
                  >
                    <Icon className="app-v2-nav-item-icon" />
                    {item.superAdminOnly && (
                      <ShieldCheckIcon className="collapsed-super-admin-badge" aria-label="Super Admin only" />
                    )}
                  </Link>
                </Tooltip.Trigger>
                <Tooltip.Portal>
                  <Tooltip.Content
                    side="right"
                    sideOffset={8}
                    className="app-v2-collapsed-tooltip"
                  >
                    {item.label}
                    <Tooltip.Arrow className="app-v2-collapsed-tooltip-arrow" />
                  </Tooltip.Content>
                </Tooltip.Portal>
              </Tooltip.Root>
            );
          }

          // Parent module: icon button with flyout popover
          return (
            <Popover.Root
              key={group.id}
              open={isFlyoutOpen}
              onOpenChange={(next) => setOpenGroupId(next ? group.id : null)}
            >
              <Tooltip.Root delayDuration={300}>
                <Tooltip.Trigger asChild>
                  <Popover.Trigger asChild>
                    <button
                      type="button"
                      data-testid={`collapsed-nav-${group.id}`}
                      aria-label={group.label}
                      aria-expanded={isFlyoutOpen}
                      aria-haspopup="menu"
                      onClick={() => handleGroupClick(group)}
                      className={`app-v2-collapsed-icon-btn ${isGroupActive ? 'active' : ''} ${group.superAdminOnly ? 'collapsed-super-admin' : ''}`}
                    >
                      <GroupIcon className="app-v2-nav-item-icon" />
                      {group.superAdminOnly && (
                        <ShieldCheckIcon className="collapsed-super-admin-badge" aria-label="Super Admin only" />
                      )}
                    </button>
                  </Popover.Trigger>
                </Tooltip.Trigger>
                <Tooltip.Portal>
                  <Tooltip.Content
                    side="right"
                    sideOffset={8}
                    className="app-v2-collapsed-tooltip"
                  >
                    {group.label}
                    <Tooltip.Arrow className="app-v2-collapsed-tooltip-arrow" />
                  </Tooltip.Content>
                </Tooltip.Portal>
              </Tooltip.Root>

              <Popover.Portal>
                <Popover.Content
                  side="right"
                  sideOffset={8}
                  align="start"
                  data-testid={`collapsed-flyout-${group.id}`}
                  className="app-v2-collapsed-flyout"
                  onEscapeKeyDown={() => setOpenGroupId(null)}
                >
                  <div className="app-v2-collapsed-flyout-header">{group.label}</div>
                  <div className="app-v2-collapsed-flyout-items">
                    {group.items.map((item) => {
                      const Icon = item.icon;
                      const active = isActive(item.path);
                      return (
                        <Link
                          key={item.path}
                          to={item.path}
                          data-testid={`collapsed-flyout-item-${item.testId}`}
                          onClick={handleChildNavigate}
                          aria-current={active ? 'page' : undefined}
                          className={`app-v2-collapsed-flyout-item ${active ? 'active' : ''}`}
                        >
                          <Icon className="app-v2-nav-item-icon" />
                          <span>{item.label}</span>
                        </Link>
                      );
                    })}
                  </div>
                  <Popover.Arrow className="app-v2-collapsed-flyout-arrow" />
                </Popover.Content>
              </Popover.Portal>
            </Popover.Root>
          );
        })}
      </nav>

      {/* Logout at bottom */}
      <div className="app-v2-collapsed-footer">
        <Tooltip.Root delayDuration={300}>
          <Tooltip.Trigger asChild>
            <button
              type="button"
              onClick={onLogout}
              data-testid="collapsed-logout-button"
              aria-label="Logout"
              className="app-v2-collapsed-icon-btn"
            >
              <ArrowRightOnRectangleIcon className="app-v2-nav-item-icon" />
            </button>
          </Tooltip.Trigger>
          <Tooltip.Portal>
            <Tooltip.Content
              side="right"
              sideOffset={8}
              className="app-v2-collapsed-tooltip"
            >
              Logout
              <Tooltip.Arrow className="app-v2-collapsed-tooltip-arrow" />
            </Tooltip.Content>
          </Tooltip.Portal>
        </Tooltip.Root>
      </div>
    </Tooltip.Provider>
  );
};

export default CollapsedSidebarNav;
