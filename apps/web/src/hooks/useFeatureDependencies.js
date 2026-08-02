/**
 * useFeatureDependencies — Runtime feature dependency checking (TS-SEC-08).
 *
 * Fetches the `feature_dependencies` table once (all rows) and caches them
 * via React Query. Exposes `useFeatureDependencies(featureKey)` which returns
 * the missing `requires` and `recommends` dependencies for a given feature,
 * based on the current feature-flag state from `useFeatureFlags()`.
 *
 * DB schema (feature_dependencies):
 *   feature_key            — the feature that has the dependency
 *   depends_on_feature_key — the feature it depends on
 *   dependency_type        — 'requires' | 'recommends'
 */

import { useQuery } from '@tanstack/react-query';
import { supabase } from '../utils/supabase';
import { useAuth } from '../contexts/AuthContext';
import { useFeatureFlags } from './usePayments';
import logger from '../utils/logger';

/**
 * Fetches all rows from the `feature_dependencies` table.
 * Cached at the query level so multiple components share the same data.
 *
 * @returns {{ data: Array, isLoading: boolean, error: Object|null }}
 */
export function useAllFeatureDependencies() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['featureDependencies', user?.id],
    queryFn: async () => {
      const { data, error } = await supabase
        .from('v_feature_dependencies')
        .select('feature_key, depends_on_feature_key, dependency_type');
      if (error) {
        const status = String(error?.status ?? '');
        const code = String(error?.code ?? '').toLowerCase();
        if (
          status === '401' ||
          code === '42501' ||
          /permission denied|not authenticated|jwt/i.test(code)
        ) {
          return [];
        }
        throw error;
      }
      return data || [];
    },
    enabled: !!user?.id,
    staleTime: 1000 * 60 * 2, // 2 minutes — matches feature flags cache
  });
}

/**
 * Hook that checks whether a feature's dependencies are satisfied at runtime.
 *
 * @param {string} featureKey — the feature flag key to check dependencies for
 * @returns {{
 *   missingRequires: string[],
 *   missingRecommends: string[],
 *   isReady: boolean,
 *   isLoading: boolean,
 * }}
 */
export function useFeatureDependencies(featureKey) {
  const {
    data: allDeps,
    isLoading: depsLoading,
    error: depsError,
  } = useAllFeatureDependencies();
  const { data: featureFlags, isLoading: flagsLoading } = useFeatureFlags();

  const isLoading = depsLoading || flagsLoading;

  // Filter dependencies that belong to this feature
  const featureDeps = (allDeps || []).filter(
    (d) => d.feature_key === featureKey
  );

  // Split by dependency type
  const requiresDeps = featureDeps.filter((d) => d.dependency_type === 'requires');
  const recommendsDeps = featureDeps.filter((d) => d.dependency_type === 'recommends');

  // Find missing requires (dependency flag NOT enabled)
  const missingRequires = requiresDeps
    .filter((d) => {
      const flagVal = featureFlags?.[d.depends_on_feature_key];
      return flagVal !== true;
    })
    .map((d) => d.depends_on_feature_key);

  // Find missing recommends (dependency flag NOT enabled)
  const missingRecommends = recommendsDeps
    .filter((d) => {
      const flagVal = featureFlags?.[d.depends_on_feature_key];
      return flagVal !== true;
    })
    .map((d) => d.depends_on_feature_key);

  if (depsError) {
    logger.warn('[useFeatureDependencies] could not load dependencies:', depsError?.message);
  }

  const isReady = missingRequires.length === 0;

  return {
    missingRequires,
    missingRecommends,
    isReady,
    isLoading,
  };
}
