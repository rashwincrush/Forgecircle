/**
 * PlacementFeatureGate — Reusable wrapper for Placement Lite UI
 * FADOS V4 Phase 1
 *
 * Renders children only when placements_enabled is true.
 * Otherwise renders FeatureUnavailable (or custom fallback).
 */

import React from 'react';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import { FeatureUnavailable } from '../shared';

export default function PlacementFeatureGate({ children, fallback }) {
  const placementsEnabled = useFeatureFlag('placements_enabled');

  if (!placementsEnabled) {
    if (fallback) return fallback;
    return (
      <FeatureUnavailable
        title="Placement Lite Unavailable"
        message="Placement Lite is not enabled yet."
      />
    );
  }

  return children;
}
