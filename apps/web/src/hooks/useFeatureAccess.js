/**
 * useFeatureAccess — Phase 6 runtime enforcement hook.
 *
 * Calls the unified `can_access_feature(feature_key, action)` RPC.
 * Falls back to the legacy `useFeatureFlag` resolution if the RPC:
 *   - returns an auth/permission error
 *   - returns an unexpected shape
 *   - times out
 *
 * This hook is designed to be a drop-in replacement for useFeatureFlagChecker
 * over time. During the transition, fail-open to legacy behavior so existing
 * feature gates don't break.
 */

import { useState, useEffect, useMemo, useCallback } from 'react';
import { useFeatureFlags, useEntitledFeatures } from './usePayments';
import { useAuth } from '../contexts/AuthContext';
import { useFeatureDependencies } from './useFeatureDependencies';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

export function useCanAccessFeature(featureKey, action = 'view') {
  const { user } = useAuth();
  const { data: featureFlags } = useFeatureFlags();
  const { data: entitledFeatures } = useEntitledFeatures();
  const { missingRequires, isLoading: depsLoading } =
    useFeatureDependencies(featureKey);

  const [rpcResult, setRpcResult] = useState({
    data: null,
    isLoading: true,
    error: null,
  });

  useEffect(() => {
    if (!user?.id || !featureKey) {
      setRpcResult({ data: null, isLoading: false, error: null });
      return;
    }

    let cancelled = false;
    async function check() {
      setRpcResult((prev) => ({ ...prev, isLoading: true, error: null }));
      try {
        const { data, error } = await supabase.rpc('can_access_feature', {
          p_feature_key: featureKey,
          p_action: action,
        });
        if (cancelled) return;
        if (error) {
          const status = String(error?.status ?? '');
          const code = String(error?.code ?? '').toLowerCase();
          const isAuthError =
            status === '401' ||
            code === '42501' ||
            /permission denied|not authenticated|jwt/i.test(code);
          setRpcResult({
            data: null,
            isLoading: false,
            error: { ...error, isAuthError },
          });
          return;
        }
        setRpcResult({ data: data === true, isLoading: false, error: null });
      } catch (err) {
        if (cancelled) return;
        logger.error('useCanAccessFeature RPC error:', err);
        setRpcResult({ data: null, isLoading: false, error: err });
      }
    }
    check();
    return () => {
      cancelled = true;
    };
  }, [user?.id, featureKey, action]);

  // Legacy fallback resolution (matches pre-Phase 6 useFeatureFlag logic)
  const legacyEnabled = useMemo(() => {
    if (!featureKey) return false;
    if (entitledFeatures && featureKey in entitledFeatures) {
      return entitledFeatures[featureKey] === true;
    }
    if (featureFlags?.[featureKey] !== true) return false;
    return true;
  }, [featureKey, entitledFeatures, featureFlags]);

  // If RPC returned a definitive answer, use it. Otherwise fail-open to legacy.
  // TS-SEC-08: After RPC returns true, also check `requires` dependencies.
  // If any required dependency is not enabled, the feature is not ready.
  const isEnabled = useMemo(() => {
    if (rpcResult.isLoading || rpcResult.error) {
      // During loading or on RPC error, still gate on deps if they're loaded
      if (!depsLoading && missingRequires.length > 0) {
        return false;
      }
      return legacyEnabled;
    }
    if (typeof rpcResult.data === 'boolean') {
      if (rpcResult.data === true && missingRequires.length > 0) {
        return false;
      }
      return rpcResult.data;
    }
    if (!depsLoading && missingRequires.length > 0) {
      return false;
    }
    return legacyEnabled;
  }, [rpcResult, legacyEnabled, missingRequires, depsLoading]);

  return {
    isEnabled,
    isLoading: rpcResult.isLoading || depsLoading,
    error: rpcResult.error,
    rpcResult: rpcResult.data,
    legacyEnabled,
    missingDependencies: missingRequires,
  };
}

/**
 * Bulk access checker. Returns a stable function that is safe to call during render.
 */
export function useFeatureAccessChecker() {
  const { user } = useAuth();
  const { data: featureFlags } = useFeatureFlags();
  const { data: entitledFeatures } = useEntitledFeatures();
  const [cache, setCache] = useState({});

  const checkAccess = useCallback(
    async (featureKey, action = 'view') => {
      if (!user?.id || !featureKey) return false;
      const cacheKey = `${featureKey}:${action}`;
      if (cache[cacheKey] !== undefined) return cache[cacheKey];

      const legacyEnabled = (() => {
        if (entitledFeatures && featureKey in entitledFeatures) {
          return entitledFeatures[featureKey] === true;
        }
        if (featureFlags?.[featureKey] !== true) return false;
        return true;
      })();

      try {
        const { data, error } = await supabase.rpc('can_access_feature', {
          p_feature_key: featureKey,
          p_action: action,
        });
        if (error) {
          logger.warn('useFeatureAccessChecker RPC error:', error);
          return legacyEnabled;
        }
        const result = data === true;
        setCache((prev) => ({ ...prev, [cacheKey]: result }));
        return result;
      } catch (err) {
        logger.error('useFeatureAccessChecker error:', err);
        return legacyEnabled;
      }
    },
    [user?.id, featureFlags, entitledFeatures, cache]
  );

  return checkAccess;
}
