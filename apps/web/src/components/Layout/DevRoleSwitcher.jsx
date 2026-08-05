/**
 * DevRoleSwitcher.jsx — Floating role switcher for dev mode only.
 *
 * Renders a fixed bottom-right widget with buttons for all 6 roles.
 * Clicking a role calls `switchDevRole` from AuthContext, which updates
 * localStorage and re-seeds the mock auth state — no re-login needed.
 *
 * PRODUCTION SAFETY:
 * - Only renders when `isDevBypass` is true (set by AuthContext dev bypass)
 * - `import.meta.env.DEV` is false in production builds, so the dev bypass
 *   never activates and this widget never renders
 * - Can also be force-hidden by setting localStorage `FC_DEV_BYPASS_AUTH` = '0'
 */

import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';

const isDevRuntime = process.env.NODE_ENV === 'development';

const ROLES = [
  { id: 'alumni', label: 'Alumni', color: '#64748b' },
  { id: 'student', label: 'Student', color: '#475569' },
  { id: 'employer', label: 'Employer', color: 'var(--fc-primary)' },
  { id: 'placement_officer', label: 'Placement', color: '#64748b' },
  { id: 'admin', label: 'Program Admin', color: '#64748b' },
  { id: 'platform_owner', label: 'Platform Owner', color: '#475569' },
];

const DevRoleSwitcher = () => {
  const { isDevBypass, switchDevRole, userRole } = useAuth();
  const navigate = useNavigate();
  const [expanded, setExpanded] = useState(true);

  // Production safety: never render if not in dev mode or bypass not active.
  // Check both the context flag AND import.meta.env.DEV for redundancy.
  if (!isDevRuntime) return null;
  if (!isDevBypass) return null;

  const currentRole = userRole || (typeof localStorage !== 'undefined'
    ? localStorage.getItem('FC_DEV_BYPASS_ROLE')
    : 'platform_owner');

  const handleRoleSwitch = (roleId) => {
    switchDevRole(roleId);
    // Navigate to /dashboard (valid for all roles) so ProtectedRoute
    // doesn't redirect to a "different screen" when the current route
    // isn't accessible by the new role.
    navigate('/dashboard', { replace: true });
  };

  return (
    <div className="dev-role-switcher">
      <div
        className="dev-role-switcher-header"
        onClick={() => setExpanded((v) => !v)}
        role="button"
        tabIndex={0}
        onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') setExpanded((v) => !v); }}
      >
        <span className="dev-role-switcher-title">
          🎭 Role Preview
        </span>
        <span className="dev-role-switcher-toggle">
          {expanded ? '▾' : '▸'}
        </span>
      </div>

      {expanded && (
        <>
          <div className="dev-role-switcher-current">
            Active: <strong style={{ color: ROLES.find((r) => r.id === currentRole)?.color || '#fff' }}>
              {currentRole || 'none'}
            </strong>
          </div>
          <div className="dev-role-switcher-buttons">
            {ROLES.map((role) => (
              <button
                key={role.id}
                type="button"
                onClick={() => handleRoleSwitch(role.id)}
                className={`dev-role-switcher-btn ${currentRole === role.id ? 'active' : ''}`}
                style={{
                  borderLeftColor: role.color,
                  background: currentRole === role.id ? `${role.color}33` : 'transparent',
                }}
                data-testid={`dev-role-switch-${role.id}`}
              >
                <span
                  className="dev-role-switcher-dot"
                  style={{ background: role.color }}
                />
                {role.label}
              </button>
            ))}
          </div>
          <div className="dev-role-switcher-hint">
            Switch instantly — no re-login. Sidebar + permissions update live.
          </div>
        </>
      )}
    </div>
  );
};

export default DevRoleSwitcher;
