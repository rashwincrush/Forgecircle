/**
 * TenantContext — Provides the current tenant resolved from the user's
 * tenant_memberships (via current_tenant_id() / is_tenant_admin() RPCs).
 *
 * This is the foundation for Gate 2 tenant-aware UI. It is intentionally
 * separate from AuthContext so tenant state can refresh independently and
 * be consumed by layout components (V3DashboardShell / V3Sidebar) without
 * coupling to auth lifecycle.
 */

import React, { createContext, useContext, useMemo } from 'react';
import { useQuery } from '@tanstack/react-query';
import { supabase } from '../utils/supabase';

const DEFAULT_TENANT_ID = '00000000-0000-0000-0000-000000000001';

const TenantContext = createContext(null);

const defaultTenant = {
  id: DEFAULT_TENANT_ID,
  slug: 'default',
  name: 'Alumni Network',
  plan: 'alumni_connect',
  primary_color: '#2563EB',
  logo_url: null,
  settings: {},
};

async function fetchCurrentTenant() {
  try {
    const { data: tenantId, error: idError } = await supabase.schema('public').rpc('current_tenant_id');
    if (idError) throw idError;
    const resolvedId = tenantId || DEFAULT_TENANT_ID;

    const { data: tenant, error: tenantError } = await supabase
      .schema('public')
      .from('tenants')
      .select('*')
      .eq('id', resolvedId)
      .single();

    if (tenantError || !tenant) {
      // Safe fallback if the tenant row is missing / RLS blocks read
      return { ...defaultTenant, id: resolvedId };
    }

    return {
      ...defaultTenant,
      ...tenant,
      // Ensure required fields are never undefined
      name: tenant.name || defaultTenant.name,
      slug: tenant.slug || defaultTenant.slug,
      plan: tenant.plan || defaultTenant.plan,
      primary_color: tenant.primary_color || defaultTenant.primary_color,
    };
  } catch (err) {
    return defaultTenant;
  }
}

async function fetchIsTenantAdmin() {
  try {
    const { data, error } = await supabase.schema('public').rpc('is_tenant_admin');
    if (error) throw error;
    return data === true;
  } catch (err) {
    return false;
  }
}

export function TenantProvider({ children }) {
  const {
    data: tenant,
    isLoading,
    error,
  } = useQuery({
    queryKey: ['tenant-context', 'current'],
    queryFn: fetchCurrentTenant,
    staleTime: 5 * 60 * 1000,
    retry: 1,
    throwOnError: false,
  });

  const { data: isTenantAdmin } = useQuery({
    queryKey: ['tenant-context', 'is-admin'],
    queryFn: fetchIsTenantAdmin,
    staleTime: 5 * 60 * 1000,
    retry: 1,
    throwOnError: false,
  });

  const value = useMemo(
    () => ({
      tenant: tenant || defaultTenant,
      isLoading,
      error: error || null,
      isTenantAdmin: isTenantAdmin ?? false,
    }),
    [tenant, isLoading, error, isTenantAdmin]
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

export { DEFAULT_TENANT_ID, defaultTenant };
