/**
 * useTenantConfig — Access current tenant configuration.
 * In single-tenant mode, always returns the default tenant config.
 * In multi-tenant mode, resolves based on subdomain or user membership.
 */

import { useQuery } from '@tanstack/react-query';
import { supabase } from '../utils/supabase';

const DEFAULT_TENANT_ID = '00000000-0000-0000-0000-000000000001';

async function fetchTenantConfig() {
  // In future multi-tenant: detect tenant from subdomain or user profile
  // For now: always return the default tenant
  const { data, error } = await supabase
    .from('tenants')
    .select('*')
    .eq('id', DEFAULT_TENANT_ID)
    .single();

  if (error || !data) {
    // Return safe defaults if tenant table doesn't exist yet
    return {
      id: DEFAULT_TENANT_ID,
      slug: 'default',
      name: 'Alumni Network',
      plan: 'starter',
      primary_color: '#2563EB',
      settings: {},
    };
  }

  return data;
}

export function useTenantConfig() {
  return useQuery({
    queryKey: ['tenant-config', DEFAULT_TENANT_ID],
    queryFn: fetchTenantConfig,
    staleTime: 5 * 60 * 1000, // 5 minutes
    retry: 1,
    // Don't throw on error — fall back to defaults
    throwOnError: false,
  });
}

export function useTenantPlan() {
  const { data: tenant } = useTenantConfig();
  return tenant?.plan || 'starter';
}

export { DEFAULT_TENANT_ID };
