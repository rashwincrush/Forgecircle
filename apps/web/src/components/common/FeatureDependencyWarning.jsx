import React from 'react';
import { AlertTriangle, Info } from 'lucide-react';
import { useFeatureDependencies } from '../../hooks/useFeatureDependencies';

/**
 * FeatureDependencyWarning — TS-SEC-08
 *
 * Shows a warning banner when a feature has unsatisfied dependencies.
 * - Missing `requires` deps → red/orange warning (feature will not work)
 * - Missing `recommends` deps only → softer yellow info banner
 * - No missing deps → renders nothing
 *
 * @param {{ featureKey: string }} props
 */
export default function FeatureDependencyWarning({ featureKey }) {
  const { missingRequires, missingRecommends, isLoading } =
    useFeatureDependencies(featureKey);

  if (isLoading || !featureKey) return null;

  const hasMissingRequires = missingRequires.length > 0;
  const hasMissingRecommends = missingRecommends.length > 0;

  if (!hasMissingRequires && !hasMissingRecommends) return null;

  // ─── Hard requirement: red/orange banner ──────────────────────────────
  if (hasMissingRequires) {
    const depList = missingRequires.join(', ');
    return (
      <div className="rounded-lg border border-orange-300 bg-orange-50 p-4 shadow-sm">
        <div className="flex items-start gap-3">
          <AlertTriangle className="h-5 w-5 flex-shrink-0 text-orange-600 mt-0.5" />
          <div className="flex-1">
            <p className="text-sm font-semibold text-orange-800">
              This feature requires {depList} to be enabled. Please contact an
              administrator.
            </p>
            <p className="text-xs text-orange-600 mt-1">
              The feature will not function correctly until the required
              dependencies are activated.
            </p>
          </div>
        </div>
      </div>
    );
  }

  // ─── Soft recommendation: yellow info banner ──────────────────────────
  const depList = missingRecommends.join(', ');
  return (
    <div className="rounded-lg border border-yellow-300 bg-yellow-50 p-4 shadow-sm">
      <div className="flex items-start gap-3">
        <Info className="h-5 w-5 flex-shrink-0 text-yellow-600 mt-0.5" />
        <div className="flex-1">
          <p className="text-sm font-semibold text-yellow-800">
            This feature works best with {depList} enabled.
          </p>
          <p className="text-xs text-yellow-600 mt-1">
            Some functionality may be limited. Consider contacting an
            administrator to enable the recommended dependencies.
          </p>
        </div>
      </div>
    </div>
  );
}
