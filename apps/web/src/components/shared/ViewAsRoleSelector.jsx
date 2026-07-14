/**
 * ViewAsRoleSelector — Admin UI to start a role preview
 *
 * Shows a dropdown of 7 roles. When a role is selected, starts preview mode.
 * Only visible to super_admin. Shown in the Founder Cockpit.
 */

import React, { useState } from 'react';
import { EyeIcon, UserCircleIcon } from '@heroicons/react/24/outline';
import { useViewAsRole, PREVIEW_ROLES } from '../../contexts/ViewAsRoleContext';
import { useAuth } from '../../contexts/AuthContext';

export default function ViewAsRoleSelector() {
  const { isPreviewMode, startPreview, exitPreview, previewRole } = useViewAsRole();
  const { getUserRole } = useAuth();
  const realRole = getUserRole();
  const [selectedRole, setSelectedRole] = useState('');

  if (realRole !== 'super_admin') return null;

  if (isPreviewMode) {
    return (
      <div className="bg-amber-50 border border-amber-300 rounded-lg p-4">
        <div className="flex items-center gap-2 text-amber-800">
          <EyeIcon className="h-5 w-5" />
          <span className="font-medium text-sm">
            Preview active: viewing as {previewRole}
          </span>
        </div>
        <button
          onClick={exitPreview}
          className="mt-2 px-3 py-1.5 text-sm font-medium rounded bg-amber-600 text-white hover:bg-amber-700"
        >
          Exit Preview
        </button>
      </div>
    );
  }

  const handleStart = () => {
    if (!selectedRole) return;
    startPreview(selectedRole);
    setSelectedRole('');
  };

  return (
    <div className="bg-white border border-gray-200 rounded-lg p-4 space-y-3">
      <div className="flex items-center gap-2">
        <UserCircleIcon className="h-5 w-5 text-gray-600" />
        <h3 className="text-sm font-semibold text-gray-900">View As Role</h3>
      </div>
      <p className="text-xs text-gray-500">
        Preview the app exactly as another role sees it. Read-only — no writes allowed.
        Auto-expires after 30 minutes.
      </p>
      <div className="flex gap-2">
        <select
          value={selectedRole}
          onChange={(e) => setSelectedRole(e.target.value)}
          className="flex-1 rounded-md border-gray-300 shadow-sm text-sm focus:border-blue-500 focus:ring-blue-500"
        >
          <option value="">Select a role to preview...</option>
          {PREVIEW_ROLES.map((r) => (
            <option key={r.key} value={r.key}>
              {r.label} — {r.description}
            </option>
          ))}
        </select>
        <button
          onClick={handleStart}
          disabled={!selectedRole}
          className={`inline-flex items-center px-3 py-1.5 text-sm font-medium rounded-md ${
            selectedRole
              ? 'bg-blue-600 text-white hover:bg-blue-700'
              : 'bg-gray-200 text-gray-400 cursor-not-allowed'
          }`}
        >
          <EyeIcon className="h-4 w-4 mr-1" />
          Preview
        </button>
      </div>
    </div>
  );
}
