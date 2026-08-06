/**
 * RoleSwitcher — V3-styled role picker dropdown.
 *
 * Uses the REAL canonical roles from roleLabels.js (not fake roles).
 * Uses sandbox-control + sandbox-dropdown classes from sandbox-v3.css.
 */

import React, { useState, useRef, useEffect } from 'react';
import { createPortal } from 'react-dom';
import { useTranslation } from 'react-i18next';
import { ChevronDownIcon, CheckIcon } from '@heroicons/react/24/outline';
import { ROLE_LABELS } from '../../utils/roleLabels';
import './sandbox-v3.css';

// Sandbox offers only the 6 roles a prospect cares about.
// NO platform roles (platform_owner, platform_admin, etc.) — those are internal.
// NO institute_admin — it's an internal admin alias, not a role a prospect identifies with.
const SANDBOX_ROLE_KEYS = [
  { key: 'institute_owner', labelKey: 'sandbox.roles.instituteOwner', descKey: 'sandbox.roles.instituteOwnerDesc' },
  { key: 'admin', labelKey: 'sandbox.roles.admin', descKey: 'sandbox.roles.adminDesc' },
  { key: 'placement_officer', labelKey: 'sandbox.roles.placementOfficer', descKey: 'sandbox.roles.placementOfficerDesc' },
  { key: 'alumni', labelKey: 'sandbox.roles.alumni', descKey: 'sandbox.roles.alumniDesc' },
  { key: 'student', labelKey: 'sandbox.roles.student', descKey: 'sandbox.roles.studentDesc' },
  { key: 'employer', labelKey: 'sandbox.roles.employer', descKey: 'sandbox.roles.employerDesc' },
];

export default function RoleSwitcher({ activeRole, onRoleChange }) {
  const { t } = useTranslation();
  const [open, setOpen] = useState(false);
  const [buttonRect, setButtonRect] = useState(null);
  const buttonRef = useRef(null);
  const containerRef = useRef(null);
  const current = SANDBOX_ROLE_KEYS.find((r) => r.key === activeRole) || SANDBOX_ROLE_KEYS[0];

  useEffect(() => {
    if (open && buttonRef.current) {
      setButtonRect(buttonRef.current.getBoundingClientRect());
    }
  }, [open]);

  // Click-outside + Escape handler — replaces the full-screen backdrop overlay
  // The backdrop approach caused flickering because it covered the button itself
  useEffect(() => {
    if (!open) return;
    const handleClickOutside = (e) => {
      if (containerRef.current && !containerRef.current.contains(e.target)) {
        // Also check if click is inside the portal dropdown (which is outside containerRef)
        const dropdown = document.querySelector('.sandbox-dropdown[data-portal="role-switcher"]');
        if (dropdown && dropdown.contains(e.target)) return;
        setOpen(false);
      }
    };
    const handleEscape = (e) => {
      if (e.key === 'Escape') setOpen(false);
    };
    // Use mousedown to catch the event before other handlers
    document.addEventListener('mousedown', handleClickOutside);
    document.addEventListener('keydown', handleEscape);
    return () => {
      document.removeEventListener('mousedown', handleClickOutside);
      document.removeEventListener('keydown', handleEscape);
    };
  }, [open]);

  return (
    <div ref={containerRef} style={{ position: 'relative' }}>
      <button
        ref={buttonRef}
        onClick={() => setOpen(!open)}
        className="sandbox-control"
        data-testid="sandbox-role-switcher"
        aria-label="Switch role"
        aria-expanded={open}
      >
        <span>{t(current.labelKey)}</span>
        <ChevronDownIcon className="w-3 h-3" style={{ opacity: 0.5 }} />
      </button>

      {open && createPortal(
        <div
          className="sandbox-dropdown"
          data-portal="role-switcher"
          style={{
            zIndex: 9999,
            position: 'fixed',
            top: buttonRect ? buttonRect.bottom + 8 : 'auto',
            right: buttonRect ? window.innerWidth - buttonRect.right : 'auto',
          }}
        >
          <div className="sandbox-dropdown-header">{t('sandbox.roles.viewAs')}</div>
          {SANDBOX_ROLE_KEYS.map((role) => (
            <button
              key={role.key}
              onClick={() => {
                onRoleChange(role.key);
                setOpen(false);
              }}
              data-role={role.key}
              className={`sandbox-dropdown-item ${activeRole === role.key ? 'active' : ''}`}
            >
              <div>
                <div className="sandbox-dropdown-item-label">{t(role.labelKey)}</div>
                <div className="sandbox-dropdown-item-desc">{t(role.descKey)}</div>
              </div>
              {activeRole === role.key && (
                <CheckIcon className="w-4 h-4" style={{ marginLeft: 'auto', color: 'var(--fc-primary)' }} />
              )}
            </button>
          ))}
        </div>,
        document.body
      )}
    </div>
  );
}

export { SANDBOX_ROLE_KEYS };
