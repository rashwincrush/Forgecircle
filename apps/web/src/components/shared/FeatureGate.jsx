/**
 * FeatureGate — Safe feature-flag gate with loading state.
 * ForgeRouter V4 — @UIUXAudit + @QAEngineer
 * Date: 2026-06-24
 *
 * Rules:
 * - Shows a loading spinner while auth/profile or feature flags are still resolving.
 * - Does NOT render the fallback `FeatureUnavailable` until the flag state has fully resolved.
 * - Renders children only when the flag is explicitly enabled === true.
 * - Preserves role/plan/tier checks from useFeatureFlag.
 * - Phase 6 (P2-2 fix): Calls `can_access_feature` RPC for backend-canonical enforcement,
 *   combining global flag + tenant entitlement + role permission in one server-side check.
 *   Falls back to legacy entitlement/flag resolution if the RPC errors (fail-open for UX).
 *
 * Use inside a ProtectedRoute (or after auth is established) so the gate is not
 * evaluated for unauthenticated visitors.
 */

import React from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlags, useEntitledFeatures } from '../../hooks/usePayments';
import { TIER_GATES } from '../../hooks/useFeatureFlag';
import { useCanAccessFeature } from '../../hooks/useFeatureAccess';
import { LoadingSpinner } from './ListStates';
import FeatureUnavailable from './FeatureUnavailable';
import { canManagePlacement } from '../../utils/capabilityAdapter';
import { getEffectiveRole } from '../../utils/roleRouting';

export default function FeatureGate({
  flag,
  children,
  fallback,
  loading,
  title = 'Feature Unavailable',
  message = 'This feature is currently disabled.',
  showUpgrade = false,
  tierBypassRoles,
}) {
  const { loading: authLoading, user, profile, userRole, permissions } = useAuth();
  const { data: featureFlags, isLoading: flagsLoading, error: flagsError } = useFeatureFlags();
  const { data: entitledFeatures, isLoading: entLoading, error: entError } = useEntitledFeatures();
  // P2-2: Backend-canonical feature access check (global flag + entitlement + role permission)
  const { isEnabled: rpcEnabled, isLoading: rpcLoading } = useCanAccessFeature(flag);

  const isResolving = authLoading || flagsLoading || entLoading || rpcLoading || !user;
  if (isResolving) {
    if (loading) return loading;
    return <LoadingSpinner message="Loading feature..." />;
  }

  if (flagsError || entError) {
    if (fallback) return fallback;
    return (
      <FeatureUnavailable
        title={title}
        message={message}
        showUpgrade={showUpgrade}
      />
    );
  }

  // Phase 6: Backend-canonical RPC verdict wins; fall back to legacy resolution
  // only when the RPC returned no definitive answer (error/timeout path inside
  // useCanAccessFeature already handles this by returning legacyEnabled).
  let flagEnabled;
  if (typeof rpcEnabled === 'boolean') {
    flagEnabled = rpcEnabled;
  } else if (entitledFeatures && flag in entitledFeatures) {
    flagEnabled = entitledFeatures[flag] === true;
  } else {
    flagEnabled = featureFlags?.[flag] === true;
  }
  const plan = profile?.plan || 'alumni_connect';
  // Use canonical permission check for tier bypass (placement staff bypasses tier gates)
  // Falls back to explicit tierBypassRoles prop if provided by caller
  const effectiveUserRole = getEffectiveRole(userRole) || userRole || '';
  const isTierBypass = tierBypassRoles
    ? tierBypassRoles.map((r) => (getEffectiveRole(r) || r).toLowerCase()).includes(effectiveUserRole.toLowerCase())
    : canManagePlacement(permissions);
  const requiredTiers = TIER_GATES[flag];
  const tierAllowed = !requiredTiers || isTierBypass || requiredTiers.includes(plan);
  const isEnabled = flagEnabled && tierAllowed;

  if (!isEnabled) {
    if (fallback) return fallback;
    return (
      <FeatureUnavailable
        title={title}
        message={message}
        showUpgrade={showUpgrade}
      />
    );
  }

  return children;
}
