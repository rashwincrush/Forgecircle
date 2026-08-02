/**
 * PlacementFeatureGate — Reusable wrapper for Placement Lite UI
 * ForgeRouter V4 Phase 1
 *
 * Renders children only when placements_enabled is true.
 * Otherwise renders FeatureUnavailable (or custom fallback).
 *
 * A2 fix: When the flag is disabled, show a graceful degradation message
 * that informs users their existing data is preserved, rather than just
 * "not enabled yet".
 */

import React from 'react';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import { FeatureUnavailable } from '../shared';

export default function PlacementFeatureGate({ children, fallback, preserveMessage = false }) {
  const placementsEnabled = useFeatureFlag('placements_enabled');

  if (!placementsEnabled) {
    if (fallback) return fallback;
    return (
      <FeatureUnavailable
        title="Placement Module Temporarily Unavailable"
        message={
          preserveMessage
            ? "The placement module has been temporarily disabled. Your existing applications, drives, and offers are preserved and will be accessible when the module is re-enabled. Please contact your placement office if you need immediate assistance."
            : "Placement Lite is not enabled yet."
        }
      />
    );
  }

  return children;
}
