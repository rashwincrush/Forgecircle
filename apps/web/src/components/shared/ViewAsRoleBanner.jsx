/**
 * ViewAsRoleBanner — Sticky banner shown when role preview or tenant view-as is active
 *
 * Displays: "Viewing as [Role] — Read Only — [time remaining] — [Exit]"
 * Blocks interaction with the page behind it (z-index above everything).
 *
 * Two modes:
 * - Role preview (platform_owner): amber banner, "Viewing as [Role]"
 * - Tenant view-as (platform_support): blue banner, "Viewing [Tenant] as [Role]"
 */

import React, { useState, useEffect } from 'react';
import { EyeIcon, XMarkIcon, ClockIcon } from '@heroicons/react/24/outline';
import { useViewAsRole } from '../../contexts/ViewAsRoleContext';

const ROLE_LABELS = {
  admin: 'Program Admin',
  institute_owner: 'Institute Owner',
  alumni: 'Alumni',
  student: 'Student',
  employer: 'Employer',
  placement_officer: 'Placement Officer',
  mentor: 'Mentor',
};

export default function ViewAsRoleBanner() {
  const {
    previewRole, isPreviewMode, exitPreview, previewStartedAt, previewDurationMs,
    tenantViewAs, isTenantViewAsMode, exitTenantViewAs,
  } = useViewAsRole();
  const [remainingMs, setRemainingMs] = useState(0);

  // Timer for role preview mode
  useEffect(() => {
    if (!isPreviewMode || !previewStartedAt) return;
    const interval = setInterval(() => {
      const elapsed = Date.now() - previewStartedAt;
      const remaining = Math.max(0, previewDurationMs - elapsed);
      setRemainingMs(remaining);
      if (remaining <= 0) clearInterval(interval);
    }, 1000);
    return () => clearInterval(interval);
  }, [isPreviewMode, previewStartedAt, previewDurationMs]);

  // Timer for tenant view-as mode
  useEffect(() => {
    if (!isTenantViewAsMode || !tenantViewAs?.expiresAt) return;
    const interval = setInterval(() => {
      const remaining = Math.max(0, new Date(tenantViewAs.expiresAt).getTime() - Date.now());
      setRemainingMs(remaining);
      if (remaining <= 0) clearInterval(interval);
    }, 1000);
    return () => clearInterval(interval);
  }, [isTenantViewAsMode, tenantViewAs?.expiresAt]);

  if (!isPreviewMode && !isTenantViewAsMode) return null;

  const remainingMin = Math.floor(remainingMs / 60000);
  const remainingSec = Math.floor((remainingMs % 60000) / 1000);
  const timeLabel = `${remainingMin}:${remainingSec.toString().padStart(2, '0')}`;

  // Tenant view-as mode (blue banner)
  if (isTenantViewAsMode && tenantViewAs) {
    return (
      <div
        className="fixed top-0 left-0 right-0 z-[9999] bg-blue-600 text-white shadow-lg"
        role="alert"
        aria-live="polite"
      >
        <div className="flex items-center justify-between px-4 py-2">
          <div className="flex items-center gap-3 text-sm font-medium">
            <EyeIcon className="h-5 w-5 flex-shrink-0" />
            <span>
              Viewing <strong className="font-bold">{tenantViewAs.tenantName}</strong> as{' '}
              <strong className="font-bold">{ROLE_LABELS[tenantViewAs.role] || tenantViewAs.role}</strong>
              <span className="mx-2 opacity-75">|</span>
              <span className="opacity-90">Read Only — no data export</span>
            </span>
            <span className="flex items-center gap-1 ml-2 px-2 py-0.5 rounded bg-blue-700 text-xs">
              <ClockIcon className="h-3.5 w-3.5" />
              {timeLabel}
            </span>
          </div>
          <button
            onClick={exitTenantViewAs}
            className="flex items-center gap-1 px-3 py-1 rounded bg-white text-blue-700 text-sm font-medium hover:bg-blue-50 transition-colors"
          >
            <XMarkIcon className="h-4 w-4" />
            Exit View-As
          </button>
        </div>
      </div>
    );
  }

  // Role preview mode (amber banner — original behavior)
  return (
    <div
      className="fixed top-0 left-0 right-0 z-[9999] bg-amber-500 text-white shadow-lg"
      role="alert"
      aria-live="polite"
    >
      <div className="flex items-center justify-between px-4 py-2">
        <div className="flex items-center gap-3 text-sm font-medium">
          <EyeIcon className="h-5 w-5 flex-shrink-0" />
          <span>
            Viewing as <strong className="font-bold">{ROLE_LABELS[previewRole] || previewRole}</strong>
            <span className="mx-2 opacity-75">|</span>
            <span className="opacity-90">Read Only — writes are blocked</span>
          </span>
          <span className="flex items-center gap-1 ml-2 px-2 py-0.5 rounded bg-amber-600 text-xs">
            <ClockIcon className="h-3.5 w-3.5" />
            {timeLabel}
          </span>
        </div>
        <button
          onClick={exitPreview}
          className="flex items-center gap-1 px-3 py-1 rounded bg-white text-amber-700 text-sm font-medium hover:bg-amber-50 transition-colors"
        >
          <XMarkIcon className="h-4 w-4" />
          Exit Preview
        </button>
      </div>
    </div>
  );
}
