/**
 * FeatureGate — Safe feature-flag gate with loading state.
 * FADOS V4 — @UIUXAudit + @QAEngineer
 * Date: 2026-06-24
 *
 * Rules:
 * - Shows a loading spinner while auth/profile or feature flags are still resolving.
 * - Does NOT render the fallback `FeatureUnavailable` until the flag state has fully resolved.
 * - Renders children only when the flag is explicitly enabled === true.
 * - Preserves role/plan/tier checks from useFeatureFlag.
 *
 * Use inside a ProtectedRoute (or after auth is established) so the gate is not
 * evaluated for unauthenticated visitors.
 */

import React from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlags, useEntitledFeatures } from '../../hooks/usePayments';
import { TIER_GATES } from '../../hooks/useFeatureFlag';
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

  const isResolving = authLoading || flagsLoading || entLoading || !user;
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

  // Phase 3: Entitlement resolution (entitlements win over global flags)
  let flagEnabled;
  if (entitledFeatures && flag in entitledFeatures) {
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
