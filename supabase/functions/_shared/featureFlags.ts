/**
 * Shared feature flag helpers for Supabase Edge Functions.
 *
 * Functions using the service role key can read `public.feature_flags` directly.
 * Functions using the anon key must read via the public API (same select policy).
 */

export async function isFeatureFlagEnabled(
  supabase: any,
  flagKey: string
): Promise<boolean> {
  try {
    // P1-SSOT: feature flags live in the forge schema.
    const { data, error } = await supabase
      .schema('public')
      .from('feature_flags')
      .select('enabled')
      .eq('key', flagKey)
      .maybeSingle();

    if (error) {
      console.error(`Feature flag lookup failed for ${flagKey}:`, error);
      return false;
    }

    return data?.enabled === true;
  } catch (err) {
    console.error(`Unexpected error checking feature flag ${flagKey}:`, err);
    return false;
  }
}

export async function requireFeatureFlag(
  supabase: any,
  flagKey: string
): Promise<void> {
  const enabled = await isFeatureFlagEnabled(supabase, flagKey);
  if (!enabled) {
    throw new Error(`Feature flag disabled: ${flagKey}`);
  }
}

/**
 * Tenant-aware feature flag check.
 * Checks both the global feature flag AND the tenant's package entitlements.
 *
 * @param supabase - Service-role Supabase client
 * @param tenantId - UUID of the tenant to check
 * @param featureKey - Feature key to verify (e.g. 'jobs_enabled', 'job_alerts_enabled')
 * @returns true if the feature is enabled for this tenant
 */
export async function isTenantFeatureEnabled(
  supabase: any,
  tenantId: string,
  featureKey: string
): Promise<boolean> {
  try {
    // First check the global flag
    const globalEnabled = await isFeatureFlagEnabled(supabase, featureKey);
    if (!globalEnabled) return false;

    // Use the canonical is_tenant_feature_enabled RPC for a single, tenant-scoped entitlement check.
    const { data, error } = await supabase.rpc('is_tenant_feature_enabled', {
      p_tenant_id: tenantId,
      p_feature_key: featureKey,
    });

    if (error) {
      console.error(`is_tenant_feature_enabled RPC failed for ${featureKey} (tenant ${tenantId}):`, error);
      // Fail closed: if we can't verify, deny
      return false;
    }

    return data === true;
  } catch (err) {
    console.error(`Unexpected error checking tenant feature ${featureKey}:`, err);
    return false;
  }
}
