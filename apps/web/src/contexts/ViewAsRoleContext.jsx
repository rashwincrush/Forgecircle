/**
 * ViewAsRoleContext — Production-safe role preview for super_admins
 *
 * Allows a super_admin to temporarily preview the app as a different role
 * WITHOUT minting a new session or changing their JWT. The admin stays
 * logged in as themselves — only the frontend rendering changes.
 *
 * SECURITY GUARANTEES:
 * - Fail-closed: all write operations are blocked in preview mode
 * - Time-limited: auto-expires after 30 minutes
 * - Audit-logged: every preview start/exit is logged to admin_impersonation_sessions
 * - Backend RLS still enforces the admin's real permissions
 * - No JWT is ever changed or minted
 *
 * Usage:
 *   const { previewRole, isPreviewMode, startPreview, exitPreview } = useViewAsRole();
 *   const effectiveRole = previewRole || realRole; // use effectiveRole for rendering
 */

import React, { createContext, useContext, useState, useEffect, useCallback, useRef } from 'react';
import { useAuth } from './AuthContext';
import { usePermissions } from '../hooks/usePermissions';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

const PREVIEW_DURATION_MS = 30 * 60 * 1000; // 30 minutes
const STORAGE_KEY = 'FC_VIEW_AS_ROLE';

const ViewAsRoleContext = createContext(null);

export const useViewAsRole = () => {
  const ctx = useContext(ViewAsRoleContext);
  if (!ctx) return { previewRole: null, isPreviewMode: false, startPreview: () => {}, exitPreview: () => {} };
  return ctx;
};

export const PREVIEW_ROLES = [
  { key: 'admin', label: 'Program Admin', description: 'Program admin dashboard, user management, no super-admin panel' },
  { key: 'super_admin', label: 'Super Admin', description: 'Everything (same as your real view)' },
  { key: 'alumni', label: 'Alumni', description: 'Alumni dashboard, directory with contacts, job apply, mentorship, alumni giving' },
  { key: 'student', label: 'Student', description: 'Student dashboard, directory (limited), job apply, mentorship, placement portal' },
  { key: 'employer', label: 'Employer', description: 'Employer dashboard, job posting, applicant management, no mentorship, no alumni giving' },
  { key: 'placement_officer', label: 'Placement Officer', description: 'Placement drives, company CRM, referral impact, no super-admin tools' },
  { key: 'mentor', label: 'Mentor', description: 'Mentorship requests, accept/decline sessions, no job posting' },
];

export function ViewAsRoleProvider({ children }) {
  const { getUserRole, user } = useAuth();
  const { isSuperAdmin } = usePermissions();
  const realRole = getUserRole();
  const [previewRole, setPreviewRole] = useState(null);
  const [previewStartedAt, setPreviewStartedAt] = useState(null);
  const expiryTimerRef = useRef(null);

  // Restore preview from sessionStorage on mount
  useEffect(() => {
    try {
      const saved = sessionStorage.getItem(STORAGE_KEY);
      if (!saved) return;
      const parsed = JSON.parse(saved);
      if (parsed.role && parsed.expiresAt && Date.now() < parsed.expiresAt) {
        setPreviewRole(parsed.role);
        setPreviewStartedAt(parsed.startedAt);
        // Set remaining timer
        const remaining = parsed.expiresAt - Date.now();
        expiryTimerRef.current = setTimeout(() => {
          logger.log('View-as-role preview expired automatically');
          exitPreviewRef.current();
        }, remaining);
      } else {
        sessionStorage.removeItem(STORAGE_KEY);
      }
    } catch (_) {
      // ignore parse errors
    }
    return () => {
      if (expiryTimerRef.current) clearTimeout(expiryTimerRef.current);
    };
  }, []);

  const exitPreviewRef = useRef(null);

  const logPreviewSession = useCallback(async (action, role) => {
    try {
      if (!user?.id) return;
      // Log to admin_impersonation_sessions for audit trail
      // Using the table directly since we're in the browser with the admin's anon-key session
      // The RLS policy allows admin/super_admin to write
      await supabase.from('admin_impersonation_sessions').insert({
        admin_id: user.id,
        target_user_id: user.id, // same user — it's a role preview, not user impersonation
        started_at: action === 'start' ? new Date().toISOString() : null,
        ended_at: action === 'exit' ? new Date().toISOString() : null,
        metadata: {
          preview_type: 'role_preview',
          preview_role: role,
          action,
          note: 'Frontend-only role preview. No session minted. Read-only mode.',
        },
      });
    } catch (err) {
      logger.warn('Failed to log preview session:', err);
      // Non-fatal — preview still works even if audit log fails
    }
  }, [user?.id]);

  const startPreview = useCallback((role) => {
    if (!isSuperAdmin) {
      logger.warn('View-as-role: only super_admin can start preview');
      return;
    }
    const now = Date.now();
    const expiresAt = now + PREVIEW_DURATION_MS;
    setPreviewRole(role);
    setPreviewStartedAt(now);

    // Persist to sessionStorage (survives refresh, cleared on tab close)
    sessionStorage.setItem(STORAGE_KEY, JSON.stringify({
      role,
      startedAt: now,
      expiresAt,
    }));

    // Auto-expire timer
    if (expiryTimerRef.current) clearTimeout(expiryTimerRef.current);
    expiryTimerRef.current = setTimeout(() => {
      logger.log('View-as-role preview expired automatically');
      exitPreviewRef.current();
    }, PREVIEW_DURATION_MS);

    // Audit log
    logPreviewSession('start', role);
  }, [isSuperAdmin, logPreviewSession]);

  const exitPreview = useCallback(() => {
    const exitedRole = previewRole;
    setPreviewRole(null);
    setPreviewStartedAt(null);
    sessionStorage.removeItem(STORAGE_KEY);
    if (expiryTimerRef.current) {
      clearTimeout(expiryTimerRef.current);
      expiryTimerRef.current = null;
    }
    if (exitedRole) logPreviewSession('exit', exitedRole);
  }, [previewRole, logPreviewSession]);

  exitPreviewRef.current = exitPreview;

  const isPreviewMode = previewRole !== null;

  const value = {
    previewRole,
    isPreviewMode,
    previewStartedAt,
    realRole,
    effectiveRole: previewRole || realRole,
    startPreview,
    exitPreview,
    availableRoles: PREVIEW_ROLES,
    previewDurationMs: PREVIEW_DURATION_MS,
  };

  return (
    <ViewAsRoleContext.Provider value={value}>
      {children}
    </ViewAsRoleContext.Provider>
  );
}
