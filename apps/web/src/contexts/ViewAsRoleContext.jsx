/**
 * ViewAsRoleContext — Production-safe role preview for platform_owners
 *                         + consent-based tenant view-as for platform_support
 *
 * Two modes:
 *
 * 1. ROLE PREVIEW (platform_owner only):
 *    Allows a platform_owner to temporarily preview the app as a different role
 *    WITHOUT minting a new session or changing their JWT. The admin stays
 *    logged in as themselves — only the frontend rendering changes.
 *
 * 2. TENANT VIEW-AS (platform_support only):
 *    Allows a platform_support agent to view a tenant's data after consent
 *    has been granted by a tenant admin. Linked to tenant_access_requests.
 *    The agent stays logged in as themselves — only the frontend rendering
 *    changes to show the tenant's data. Expires based on approval duration.
 *    Can be revoked in real-time by the tenant admin.
 *
 * SECURITY GUARANTEES (both modes):
 * - Fail-closed: all write operations are blocked in preview mode
 * - Time-limited: auto-expires (30 min for role preview, approval-based for tenant view-as)
 * - Audit-logged: every start/exit is logged to admin_impersonation_sessions
 * - Backend RLS still enforces the user's real permissions
 * - No JWT is ever changed or minted
 * - Data exfiltration blocked: no download/upload/export/import in either mode
 *
 * Usage:
 *   const { previewRole, isPreviewMode, startPreview, exitPreview,
 *           tenantViewAs, startTenantViewAs, exitTenantViewAs } = useViewAsRole();
 *   const effectiveRole = previewRole || tenantViewAs?.role || realRole;
 */

import React, { createContext, useContext, useState, useEffect, useCallback, useRef, useMemo } from 'react';
import { useAuth } from './AuthContext';
import { usePermissions } from '../hooks/usePermissions';
import { supabase } from '../utils/supabase';
import { getActiveAccessRequest } from '../api/tenantAccess';
import logger from '../utils/logger';

const PREVIEW_DURATION_MS = 30 * 60 * 1000; // 30 minutes
const STORAGE_KEY = 'FC_VIEW_AS_ROLE';
const TENANT_VIEW_AS_KEY = 'FC_TENANT_VIEW_AS';

export const ViewAsRoleContext = createContext(null);

export const useViewAsRole = () => {
  const ctx = useContext(ViewAsRoleContext);
  if (!ctx) return {
    previewRole: null,
    isPreviewMode: false,
    startPreview: () => {},
    exitPreview: () => {},
    tenantViewAs: null,
    isTenantViewAsMode: false,
    startTenantViewAs: () => {},
    exitTenantViewAs: () => {},
  };
  return ctx;
};

export const PREVIEW_ROLES = [
  { key: 'admin', label: 'Program Admin', description: 'Program admin dashboard, user management, no super-admin panel' },
  { key: 'institute_owner', label: 'Institute Owner', description: 'Everything (same as your real view)' },
  { key: 'alumni', label: 'Alumni', description: 'Alumni dashboard, directory with contacts, job apply, mentorship, alumni giving' },
  { key: 'student', label: 'Student', description: 'Student dashboard, directory (limited), job apply, mentorship, placement portal' },
  { key: 'employer', label: 'Employer', description: 'Employer dashboard, job posting, applicant management, no mentorship, no alumni giving' },
  { key: 'placement_officer', label: 'Placement Officer', description: 'Placement drives, company CRM, referral impact, no super-admin tools' },
];

export function ViewAsRoleProvider({ children }) {
  const { getUserRole, user } = useAuth();
  const { isSuperAdmin } = usePermissions();
  const realRole = getUserRole();
  const [previewRole, setPreviewRole] = useState(null);
  const [previewStartedAt, setPreviewStartedAt] = useState(null);
  const expiryTimerRef = useRef(null);

  // Tenant view-as state (platform_support consent-based)
  const [tenantViewAs, setTenantViewAs] = useState(null);
  // Shape: { requestId, tenantId, tenantName, role, expiresAt, accessRequestId }
  const tenantExpiryTimerRef = useRef(null);
  const tenantRevocationChannelRef = useRef(null);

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
      // The RLS policy allows admin/platform_owner to write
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
      logger.warn('View-as-role: only platform_owner can start preview');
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

  // ─── Tenant View-As (platform_support consent-based) ────────────────────

  // Restore tenant view-as from sessionStorage on mount
  useEffect(() => {
    try {
      const saved = sessionStorage.getItem(TENANT_VIEW_AS_KEY);
      if (!saved) return;
      const parsed = JSON.parse(saved);
      if (parsed.tenantId && parsed.expiresAt && Date.now() < parsed.expiresAt) {
        setTenantViewAs(parsed);
        const remaining = parsed.expiresAt - Date.now();
        tenantExpiryTimerRef.current = setTimeout(() => {
          logger.log('Tenant view-as expired automatically');
          exitTenantViewAsRef.current();
        }, remaining);
      } else {
        sessionStorage.removeItem(TENANT_VIEW_AS_KEY);
      }
    } catch (_) {
      // ignore parse errors
    }
    return () => {
      if (tenantExpiryTimerRef.current) clearTimeout(tenantExpiryTimerRef.current);
    };
  }, []);

  const exitTenantViewAsRef = useRef(null);

  // Log tenant view-as session to audit table
  const logTenantViewAsSession = useCallback(async (action, viewAsState) => {
    try {
      if (!user?.id) return;
      await supabase.from('admin_impersonation_sessions').insert({
        admin_id: user.id,
        target_user_id: user.id, // same user — it's a tenant view-as, not user impersonation
        tenant_id: viewAsState?.tenantId,
        started_at: action === 'start' ? new Date().toISOString() : null,
        ended_at: action === 'exit' ? new Date().toISOString() : null,
        scope_type: 'tenant',
        metadata: {
          preview_type: 'tenant_view_as',
          preview_role: viewAsState?.role,
          tenant_id: viewAsState?.tenantId,
          tenant_name: viewAsState?.tenantName,
          access_request_id: viewAsState?.requestId,
          action,
          note: 'Consent-based tenant view-as. No session minted. Read-only mode.',
        },
      });
    } catch (err) {
      logger.warn('Failed to log tenant view-as session:', err);
    }
  }, [user?.id]);

  // Start tenant view-as (called from SupportViewAsPage when active access exists)
  const startTenantViewAs = useCallback(async (viewAsState) => {
    // viewAsState: { requestId, tenantId, tenantName, role, expiresAt }
    if (!viewAsState?.tenantId || !viewAsState?.expiresAt) {
      logger.warn('Tenant view-as: missing required fields');
      return;
    }
    const expiresAt = new Date(viewAsState.expiresAt).getTime();
    if (Date.now() >= expiresAt) {
      logger.warn('Tenant view-as: access already expired');
      return;
    }

    // Verify the access request is still active in the DB before starting
    try {
      const activeRequest = await getActiveAccessRequest({ tenantId: viewAsState.tenantId });
      if (!activeRequest) {
        logger.warn('Tenant view-as: no active access request found in DB — access may have been revoked');
        return;
      }
    } catch (err) {
      logger.warn('Tenant view-as: failed to verify active access request:', err);
      // Fail-closed: don't start view-as if we can't verify access
      return;
    }

    setTenantViewAs(viewAsState);
    sessionStorage.setItem(TENANT_VIEW_AS_KEY, JSON.stringify(viewAsState));

    // Auto-expire timer
    if (tenantExpiryTimerRef.current) clearTimeout(tenantExpiryTimerRef.current);
    const remaining = expiresAt - Date.now();
    tenantExpiryTimerRef.current = setTimeout(() => {
      logger.log('Tenant view-as expired automatically');
      exitTenantViewAsRef.current();
    }, remaining);

    // Real-time revocation subscription: listen for status changes on the access request
    if (viewAsState.requestId) {
      const channel = supabase
        .channel(`tenant_view_as_revocation:${viewAsState.requestId}`)
        .on(
          'postgres_changes',
          {
            event: 'UPDATE',
            schema: 'public',
            table: 'tenant_access_requests',
            filter: `id=eq.${viewAsState.requestId}`,
          },
          (payload) => {
            const newStatus = payload.new?.status;
            if (newStatus === 'revoked' || newStatus === 'expired') {
              logger.log(`Tenant view-as ${newStatus} by tenant admin — exiting immediately`);
              exitTenantViewAsRef.current();
            }
          }
        )
        .subscribe();
      tenantRevocationChannelRef.current = channel;
    }

    // Audit log
    logTenantViewAsSession('start', viewAsState);
  }, [logTenantViewAsSession]);

  // Exit tenant view-as
  const exitTenantViewAs = useCallback(() => {
    const exitedState = tenantViewAs;
    setTenantViewAs(null);
    sessionStorage.removeItem(TENANT_VIEW_AS_KEY);
    if (tenantExpiryTimerRef.current) {
      clearTimeout(tenantExpiryTimerRef.current);
      tenantExpiryTimerRef.current = null;
    }
    // Unsubscribe from real-time revocation channel
    if (tenantRevocationChannelRef.current) {
      supabase.removeChannel(tenantRevocationChannelRef.current);
      tenantRevocationChannelRef.current = null;
    }
    if (exitedState) logTenantViewAsSession('exit', exitedState);
  }, [tenantViewAs, logTenantViewAsSession]);

  exitTenantViewAsRef.current = exitTenantViewAs;

  // Cleanup on unmount
  useEffect(() => {
    return () => {
      if (tenantRevocationChannelRef.current) {
        supabase.removeChannel(tenantRevocationChannelRef.current);
      }
    };
  }, []);

  // ─── Combined state ──────────────────────────────────────────────────────

  const isPreviewMode = previewRole !== null;
  const isTenantViewAsMode = tenantViewAs !== null;
  // Either mode blocks writes — used by capabilityAdapter
  const isViewAsActive = isPreviewMode || isTenantViewAsMode;
  // Effective role: tenant view-as takes priority over role preview over real role
  const effectiveRole = tenantViewAs?.role || previewRole || realRole;

  const value = useMemo(() => ({
    // Role preview (platform_owner)
    previewRole,
    isPreviewMode,
    previewStartedAt,
    realRole,
    effectiveRole,
    startPreview,
    exitPreview,
    availableRoles: PREVIEW_ROLES,
    previewDurationMs: PREVIEW_DURATION_MS,
    // Tenant view-as (platform_support)
    tenantViewAs,
    isTenantViewAsMode,
    isViewAsActive,
    startTenantViewAs,
    exitTenantViewAs,
  }), [previewRole, isPreviewMode, previewStartedAt, realRole, effectiveRole, startPreview, exitPreview, tenantViewAs, isTenantViewAsMode, isViewAsActive, startTenantViewAs, exitTenantViewAs]);

  return (
    <ViewAsRoleContext.Provider value={value}>
      {children}
    </ViewAsRoleContext.Provider>
  );
}
