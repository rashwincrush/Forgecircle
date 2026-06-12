import { useState, useEffect, useCallback } from 'react';
import { useFeatureFlags } from './usePayments';

/**
 * Single feature flag hook with hydration safety.
 * Always returns false during SSR/hydration, loading, or error states.
 * Fail-closed: only true when the flag is explicitly enabled === true.
 */
export function useFeatureFlag(flagName) {
  const { data: featureFlags, isLoading, error } = useFeatureFlags();
  const [hydrated, setHydrated] = useState(false);

  useEffect(() => {
    setHydrated(true);
  }, []);

  if (!hydrated || isLoading || error) return false;
  if (!flagName) return false;
  return featureFlags?.[flagName] === true;
}

/**
 * Bulk feature flag checker for route-level gating.
 * Returns a stable isEnabled function that is safe to call during render.
 */
export function useFeatureFlagChecker() {
  const { data: featureFlags, isLoading, error } = useFeatureFlags();
  const [hydrated, setHydrated] = useState(false);

  useEffect(() => {
    setHydrated(true);
  }, []);

  const isEnabled = useCallback(
    (flag) => {
      if (!flag) return false;
      if (!hydrated || isLoading || error) return false;
      if (featureFlags === undefined || featureFlags === null) return false;
      return featureFlags[flag] === true;
    },
    [hydrated, isLoading, error, featureFlags]
  );

  return isEnabled;
}
