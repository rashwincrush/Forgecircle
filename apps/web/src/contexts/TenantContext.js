/**
 * TenantContext — Provides the current tenant resolved from the user's
 * tenant_memberships (via current_tenant_id() / is_institute_admin() RPCs).
 *
 * This is the foundation for Gate 2 tenant-aware UI. It is intentionally
 * separate from AuthContext so tenant state can refresh independently and
 * be consumed by layout components (V3DashboardShell / V3Sidebar) without
 * coupling to auth lifecycle.
 *
 * P1 fix (2026-08-02): No longer silently substitutes a default tenant on
 * error. Instead, exposes a `resolutionState` field so consumers can
 * differentiate between:
 *   - 'loading'      — still resolving
 *   - 'resolved'     — tenant successfully resolved
 *   - 'no_membership' — user has no tenant membership
 *   - 'error'        — tenant lookup failed (network/RPC error)
 * The default tenant is kept as a backward-compatible fallback for
 * consumers that don't yet check `resolutionState`, but the error state
 * is now visible rather than hidden.
 */

import React, { createContext, useContext, useMemo } from 'react';
import { useQuery } from '@tanstack/react-query';
import { supabase } from '../utils/supabase';
import { useAuth } from './AuthContext';

const DEFAULT_TENANT_ID = '00000000-0000-0000-0000-000000000001';

const TenantContext = createContext(null);

const defaultTenant = {
  id: DEFAULT_TENANT_ID,
  slug: 'default',
  name: 'Alumni Network',
  plan: 'alumni_connect',
  primary_color: '#475569',
  logo_url: null,
  settings: {},
};

async function fetchCurrentTenant() {
  let resolutionState = 'loading';
  try {
    const { data: tenantId, error: idError } = await supabase.schema('public').rpc('current_tenant_id');
    if (idError) throw idError;

    // No tenant ID returned — user has no active tenant membership
    if (!tenantId) {
      resolutionState = 'no_membership';
      return { ...defaultTenant, resolutionState };
    }

    const { data: tenant, error: tenantError } = await supabase
      .schema('public')
      .from('tenants')
      .select('*')
      .eq('id', tenantId)
      .single();

    if (tenantError || !tenant) {
      // Tenant row is missing or RLS blocks read — this is an error state,
      // not a silent fallback. Expose the state so the UI can show an
      // appropriate message rather than generic default branding.
      resolutionState = 'error';
      return {
        ...defaultTenant,
        id: tenantId,
        resolutionState,
        resolutionError: tenantError?.message || 'Institution record not found or access denied.',
      };
    }

    resolutionState = 'resolved';
    return {
      ...defaultTenant,
      ...tenant,
      resolutionState,
      // Ensure required fields are never undefined
      name: tenant.name || defaultTenant.name,
      slug: tenant.slug || defaultTenant.slug,
      plan: tenant.plan || defaultTenant.plan,
      primary_color: tenant.primary_color || defaultTenant.primary_color,
    };
  } catch (err) {
    // Network or RPC error — expose as error state, not silent default
    resolutionState = 'error';
    return {
      ...defaultTenant,
      resolutionState,
      resolutionError: err?.message || 'Failed to resolve institution context.',
    };
  }
}

async function fetchIsTenantAdmin() {
  try {
    const { data, error } = await supabase.schema('public').rpc('is_institute_admin');
    if (error) throw error;
    return data === true;
  } catch (err) {
    return false;
  }
}

export function TenantProvider({ children }) {
  const { user, loading: authLoading } = useAuth();
  const authReady = !!user && !authLoading;

  const {
    data: tenant,
    isLoading,
    error,
  } = useQuery({
    queryKey: ['tenant-context', 'current', user?.id],
    queryFn: fetchCurrentTenant,
    enabled: authReady,
    staleTime: 5 * 60 * 1000,
    retry: 1,
    throwOnError: false,
  });

  const { data: isTenantAdmin } = useQuery({
    queryKey: ['tenant-context', 'is-admin', user?.id],
    queryFn: fetchIsTenantAdmin,
    enabled: authReady,
    staleTime: 5 * 60 * 1000,
    retry: 1,
    throwOnError: false,
  });

  const value = useMemo(
    () => ({
      tenant: tenant || defaultTenant,
      isLoading,
      error: error || null,
      // resolutionState: 'loading' | 'resolved' | 'no_membership' | 'error'
      // Consumers should check this to show appropriate UI states.
      // If auth is still loading, we're in 'loading' state, not 'error'.
      resolutionState: tenant?.resolutionState || (isLoading || !authReady ? 'loading' : 'error'),
      resolutionError: tenant?.resolutionError || null,
      isTenantAdmin: isTenantAdmin ?? false,
    }),
    [tenant, isLoading, error, isTenantAdmin, authReady]
  );

  return <TenantContext.Provider value={value}>{children}</TenantContext.Provider>;
}

export function useTenant() {
  const context = useContext(TenantContext);
  if (!context) {
    throw new Error('useTenant must be used within a TenantProvider');
  }
  return context;
}

export function useTenantConfig() {
  const context = useContext(TenantContext);
  // Always run the fallback query so hook order is deterministic regardless
  // of whether a TenantProvider is present.
  const fallbackQuery = useQuery({
    queryKey: ['tenant-config', 'current'],
    queryFn: fetchCurrentTenant,
    staleTime: 5 * 60 * 1000,
    retry: 1,
    throwOnError: false,
  });
  if (context) {
    return {
      data: context.tenant,
      isLoading: context.isLoading,
      error: context.error,
    };
  }
  // Fallback for any consumers outside a TenantProvider (safe migration path)
  return fallbackQuery;
}

export function useTenantPlan() {
  const config = useTenantConfig();
  return config?.data?.plan || 'alumni_connect';
}

export function useTenantSupportsStudentAudience() {
  return useQuery({
    queryKey: ['tenant-supports-student-audience'],
    queryFn: async () => {
      const { data, error } = await supabase
        .schema('public')
        .rpc('is_package_supporting_student_audience');
      if (error) {
        // Fail open for unknown/broken packages to avoid blocking forms
        console.warn('is_package_supporting_student_audience failed:', error);
        return true;
      }
      return !!data;
    },
    staleTime: 5 * 60 * 1000,
    retry: 1,
  });
}

export { DEFAULT_TENANT_ID, defaultTenant };
