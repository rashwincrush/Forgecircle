import { useState, useEffect, useCallback, useMemo, useRef } from 'react';
import { useFeatureFlags, useEntitledFeatures } from './usePayments';
import { useAuth } from '../contexts/AuthContext';
import { useCanAccessFeature } from './useFeatureAccess';
import { useFeatureDependencies } from './useFeatureDependencies';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { isAdminLike as isAdminLikeHelper } from '../utils/roles';

/**
 * Tier gates for plan-aware feature flags.
 * Maps flag names to arrays of allowed plans.
 * Admin/super_admin bypass plan checks.
 *
 * NOTE: Tier gates have been REMOVED (set to empty object) as of 2026-07-08.
 * All features are now available to all users regardless of plan.
 * The DB feature_flags table remains the single source of truth for enabling/disabling features.
 * To re-enable tier gating in the future, populate this object with flag-to-plans mappings.
 */
export const TIER_GATES = {};

/**
 * Single feature flag hook with hydration safety and optional tier enforcement.
 * Always returns false during SSR/hydration, loading, or error states.
 * Fail-closed: only true when the flag is explicitly enabled === true.
 */
export function useFeatureFlag(flagName) {
  const { data: featureFlags, isLoading: flagsLoading, error: flagsError } = useFeatureFlags();
  const { data: entitledFeatures, isLoading: entLoading, error: entError } = useEntitledFeatures();
  const { profile, role } = useAuth();
  const { isEnabled: accessEnabled, isLoading: accessLoading } = useCanAccessFeature(flagName);
  const { missingRequires, isLoading: depsLoading } = useFeatureDependencies(flagName);
  const [hydrated, setHydrated] = useState(false);

  useEffect(() => {
    setHydrated(true);
  }, []);

  const plan = profile?.plan || 'starter';
  const effectiveRole = role || '';
  const isAdminLike = isAdminLikeHelper(effectiveRole);

  const requiredTiers = TIER_GATES[flagName];
  const isLoading = flagsLoading || entLoading || accessLoading || depsLoading;
  const error = flagsError || entError;

  return useMemo(() => {
    if (!hydrated || isLoading || error) return false;
    if (!flagName) return false;

    // Phase 6: Unified feature access enforcement.
    // can_access_feature() checks global flag + entitlement + role permission.
    // We use its result when available, but still respect legacy tier gates for
    // backward compat until tier gates are fully migrated to role permissions.
    if (!accessLoading && accessEnabled === false) {
      return false;
    }

    // TS-SEC-08: Runtime feature dependency checking.
    // If any `requires` dependency is not enabled, the feature is not ready.
    if (missingRequires.length > 0) {
      logger.metric('feature_flag_dep_denied', 1, {
        flag: flagName,
        missing_requires: missingRequires.join(','),
      });
      return false;
    }

    // Phase 3: Entitlement resolution (entitlements win over global flags)
    if (entitledFeatures && flagName in entitledFeatures) {
      if (entitledFeatures[flagName] !== true) return false;
      if (requiredTiers && !isAdminLike && !requiredTiers.includes(plan)) {
        logger.metric('feature_flag_tier_denied', 1, {
          flag: flagName,
          user_plan: plan,
          required_tiers: requiredTiers.join(','),
        });
        return false;
      }
      return true;
    }

    // Fall back to global feature flags
    if (featureFlags?.[flagName] !== true) return false;

    // Tier enforcement (admins bypass)
    if (requiredTiers && !isAdminLike && !requiredTiers.includes(plan)) {
      logger.metric('feature_flag_tier_denied', 1, {
        flag: flagName,
        user_plan: plan,
        required_tiers: requiredTiers.join(','),
      });
      return false;
    }

    return true;
  }, [
    hydrated,
    isLoading,
    error,
    flagName,
    featureFlags,
    entitledFeatures,
    requiredTiers,
    isAdminLike,
    plan,
    accessLoading,
    accessEnabled,
    missingRequires,
  ]);
}

/**
 * Bulk feature flag checker for route-level gating.
 * Returns a stable isEnabled function that is safe to call during render.
 * Respects tier gates from TIER_GATES.
 *
 * Gate 1 update: every requested flag is now verified against the
 * can_access_feature RPC, which combines global flag, tenant entitlement,
 * and role permission. The RPC result is cached; while it is loading the
 * hook falls back to the legacy flag/entitlement resolution so routes do
 * not flash disabled.
 */
export function useFeatureFlagChecker() {
  const { data: featureFlags, isLoading: flagsLoading, error: flagsError } = useFeatureFlags();
  const { data: entitledFeatures, isLoading: entLoading, error: entError } = useEntitledFeatures();
  const { profile, user, role } = useAuth();
  const [hydrated, setHydrated] = useState(false);
  const [accessCache, setAccessCache] = useState({});
  const [requestQueue, setRequestQueue] = useState([]);
  const requestedRef = useRef(new Set());
  const fetchedRef = useRef(new Set());
  const isMountedRef = useRef(false);

  useEffect(() => {
    setHydrated(true);
    isMountedRef.current = true;
    return () => {
      isMountedRef.current = false;
    };
  }, []);

  const plan = profile?.plan || 'starter';
  const effectiveRole = role || '';
  const isAdminLike = isAdminLikeHelper(effectiveRole);
  const isLoading = flagsLoading || entLoading;
  const error = flagsError || entError;

  const legacyEnabled = useCallback(
    (flag) => {
      if (!flag) return false;
      if (entitledFeatures && flag in entitledFeatures) {
        if (entitledFeatures[flag] !== true) return false;
        const requiredTiers = TIER_GATES[flag];
        if (requiredTiers && !isAdminLike && !requiredTiers.includes(plan)) {
          return false;
        }
        return true;
      }
      if (featureFlags === undefined || featureFlags === null) return false;
      if (featureFlags[flag] !== true) return false;
      const requiredTiers = TIER_GATES[flag];
      if (requiredTiers && !isAdminLike && !requiredTiers.includes(plan)) {
        return false;
      }
      return true;
    },
    [featureFlags, entitledFeatures, plan, isAdminLike]
  );

  useEffect(() => {
    if (!user?.id || requestQueue.length === 0) return;
    const flagsToFetch = requestQueue.filter((f) => !fetchedRef.current.has(f));
    if (flagsToFetch.length === 0) return;
    flagsToFetch.forEach((f) => fetchedRef.current.add(f));

    flagsToFetch.forEach(async (flag) => {
      try {
        const { data, error: rpcError } = await supabase.rpc('can_access_feature', {
          p_feature_key: flag,
          p_action: 'view',
        });
        if (!isMountedRef.current) return;
        if (rpcError) {
          logger.warn('useFeatureFlagChecker can_access_feature error:', { flag, error: rpcError });
          return;
        }
        setAccessCache((prev) => ({ ...prev, [flag]: data === true }));
      } catch (err) {
        logger.error('useFeatureFlagChecker exception:', err);
      }
    });
  }, [requestQueue, user?.id]);

  const isEnabled = useCallback(
    (flag) => {
      if (!flag) return false;
      if (!hydrated || isLoading || error) return legacyEnabled(flag);
      if (accessCache[flag] !== undefined) return accessCache[flag];

      if (!requestedRef.current.has(flag)) {
        requestedRef.current.add(flag);
        setRequestQueue((prev) => (prev.includes(flag) ? prev : [...prev, flag]));
      }

      return legacyEnabled(flag);
    },
    [hydrated, isLoading, error, accessCache, legacyEnabled]
  );

  return isEnabled;
}
