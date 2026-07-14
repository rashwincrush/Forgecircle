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
import { PLACEMENT_STAFF_ROLES } from '../../utils/roles';

export default function FeatureGate({
  flag,
  children,
  fallback,
  loading,
  title = 'Feature Unavailable',
  message = 'This feature is currently disabled.',
  showUpgrade = false,
  tierBypassRoles = PLACEMENT_STAFF_ROLES,
}) {
  const { loading: authLoading, user, profile, userRole } = useAuth();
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
  const role = userRole || profile?.role || '';
  const plan = profile?.plan || 'starter';
  const isTierBypass = tierBypassRoles.map((r) => r.toLowerCase()).includes(role.toLowerCase());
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
