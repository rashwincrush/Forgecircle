/**
 * RoleSwitcher — Phase 4 confidence fix.
 *
 * Upgrades the inline <select> in SandboxPage to a visual role picker
 * that shows what each role sees. This helps prospects understand the
 * platform's role-based access control (RBAC) visually.
 *
 * Used as a popover/dropdown from the top bar.
 */

import React from 'react';

const ROLES = [
  {
    key: 'institute_owner',
    label: 'Institute Owner',
    icon: '👑',
    description: 'Full access: billing, settings, all features',
    color: 'purple',
  },
  {
    key: 'alumni_coordinator',
    label: 'Alumni Coordinator',
    icon: '📅',
    description: 'Manage alumni, events, mentorship, exports',
    color: 'blue',
  },
  {
    key: 'faculty',
    label: 'Faculty Member',
    icon: '🎓',
    description: 'View directory, post jobs, mentor students',
    color: 'green',
  },
  {
    key: 'alumni',
    label: 'Alumni Member',
    icon: '🤝',
    description: 'Update profile, attend events, apply for jobs',
    color: 'orange',
  },
  {
    key: 'student',
    label: 'Student',
    icon: '📚',
    description: 'View directory, apply for jobs, find mentors',
    color: 'teal',
  },
];

const COLOR_CLASSES = {
  purple: 'bg-purple-50 border-purple-200 text-purple-700',
  blue: 'bg-blue-50 border-blue-200 text-blue-700',
  green: 'bg-green-50 border-green-200 text-green-700',
  orange: 'bg-orange-50 border-orange-200 text-orange-700',
  teal: 'bg-teal-50 border-teal-200 text-teal-700',
};

export default function RoleSwitcher({ activeRole, onRoleChange }) {
  const [open, setOpen] = React.useState(false);
  const current = ROLES.find((r) => r.key === activeRole) || ROLES[0];

  return (
    <div className="relative">
      {/* Trigger */}
      <button
        onClick={() => setOpen(!open)}
        className="flex items-center gap-2 rounded-lg bg-white/10 border border-white/20 px-3 py-1.5 text-sm text-white hover:bg-white/20 transition-colors"
      >
        <span>{current.icon}</span>
        <span className="hidden sm:inline">{current.label}</span>
        <svg className="h-4 w-4 opacity-60" fill="none" viewBox="0 0 24 24" stroke="currentColor">
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M19 9l-7 7-7-7" />
        </svg>
      </button>

      {/* Dropdown */}
      {open && (
        <>
          <div className="fixed inset-0 z-40" onClick={() => setOpen(false)} />
          <div className="absolute right-0 mt-2 w-72 rounded-xl bg-white shadow-2xl border border-gray-200 z-50 overflow-hidden">
            <div className="px-4 py-3 border-b border-gray-100">
              <p className="text-xs font-semibold text-gray-400 uppercase tracking-wide">
                View as different role
              </p>
              <p className="text-xs text-gray-500 mt-1">
                See exactly what each user type sees
              </p>
            </div>
            <div className="p-2">
              {ROLES.map((role) => (
                <button
                  key={role.key}
                  onClick={() => {
                    onRoleChange(role.key);
                    setOpen(false);
                  }}
                  className={`w-full flex items-start gap-3 rounded-lg p-3 text-left transition-colors ${
                    activeRole === role.key
                      ? 'bg-gray-50 ring-1 ring-blue-200'
                      : 'hover:bg-gray-50'
                  }`}
                >
                  <span className="text-xl flex-shrink-0">{role.icon}</span>
                  <div className="min-w-0 flex-1">
                    <p className="text-sm font-medium text-gray-900">{role.label}</p>
                    <p className="text-xs text-gray-500">{role.description}</p>
                  </div>
                  {activeRole === role.key && (
                    <span className="text-blue-600 flex-shrink-0">✓</span>
                  )}
                </button>
              ))}
            </div>
            <div className="px-4 py-3 border-t border-gray-100 bg-gray-50">
              <p className="text-xs text-gray-500">
                💡 Roles use Row-Level Security — users only see data they're authorized for.
              </p>
            </div>
          </div>
        </>
      )}
    </div>
  );
}

export { ROLES, COLOR_CLASSES };
