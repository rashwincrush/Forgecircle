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
