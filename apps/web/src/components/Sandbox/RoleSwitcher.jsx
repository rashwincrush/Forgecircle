/**
 * RoleSwitcher — V3-styled role picker dropdown.
 *
 * Uses the REAL canonical roles from roleLabels.js (not fake roles).
 * Uses sandbox-control + sandbox-dropdown classes from sandbox-v3.css.
 */

import React from 'react';
import { useTranslation } from 'react-i18next';
import { ChevronDownIcon, CheckIcon } from '@heroicons/react/24/outline';
import { ROLE_LABELS } from '../../utils/roleLabels';
import './sandbox-v3.css';

// Sandbox offers only the 6 roles a prospect cares about.
// NO platform roles (platform_owner, platform_admin, etc.) — those are internal.
// NO tenant_admin — it's an internal admin alias, not a role a prospect identifies with.
const SANDBOX_ROLES = [
  { key: 'institute_owner', label: 'Institute Owner' },
  { key: 'admin', label: 'Program Admin' },
  { key: 'placement_officer', label: 'Placement Officer' },
  { key: 'alumni', label: 'Alumni' },
  { key: 'student', label: 'Student' },
  { key: 'employer', label: 'Employer' },
];

const ROLE_DESCRIPTIONS = {
  institute_owner: 'Full access: billing, settings, all features',
  admin: 'Manage users, content moderation, analytics, settings',
  placement_officer: 'Manage placement drives, companies, outcomes',
  alumni: 'Update profile, attend events, apply for jobs, mentor',
  student: 'View directory, apply for jobs, find mentors',
  employer: 'Post jobs, manage applicants, company profile',
};

export default function RoleSwitcher({ activeRole, onRoleChange }) {
  const { t } = useTranslation();
  const [open, setOpen] = React.useState(false);
  const current = SANDBOX_ROLES.find((r) => r.key === activeRole) || SANDBOX_ROLES[0];

  return (
    <div style={{ position: 'relative', zIndex: 100 }}>
      <button onClick={() => setOpen(!open)} className="sandbox-control" aria-label="Switch role" aria-expanded={open}>
        <span>{current.label}</span>
        <ChevronDownIcon className="w-3 h-3" style={{ opacity: 0.5 }} />
      </button>

      {open && (
        <>
          <div style={{ position: 'fixed', inset: 0, zIndex: 99 }} onClick={() => setOpen(false)} />
          <div className="sandbox-dropdown" style={{ zIndex: 101 }}>
            <div className="sandbox-dropdown-header">{t('sandbox.roles.viewAs')}</div>
            {SANDBOX_ROLES.map((role) => (
              <button
                key={role.key}
                onClick={() => {
                  onRoleChange(role.key);
                  setOpen(false);
                }}
                className={`sandbox-dropdown-item ${activeRole === role.key ? 'active' : ''}`}
              >
                <div>
                  <div className="sandbox-dropdown-item-label">{role.label}</div>
                  <div className="sandbox-dropdown-item-desc">{ROLE_DESCRIPTIONS[role.key] || ''}</div>
                </div>
                {activeRole === role.key && (
                  <CheckIcon className="w-4 h-4" style={{ marginLeft: 'auto', color: 'var(--fc-primary)' }} />
                )}
              </button>
            ))}
          </div>
        </>
      )}
    </div>
  );
}

export { SANDBOX_ROLES };
