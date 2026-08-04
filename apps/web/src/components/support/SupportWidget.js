import React, { useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import SupportLauncher from './SupportLauncher';
import SupportPanel from './SupportPanel';

/**
 * Help & Feedback OS — Support Widget (Batch 1C)
 *
 * Floating launcher + panel for:
 * - Help article search (no AI)
 * - Deterministic quick actions
 * - Support ticket creation (RPC only)
 * - My tickets list
 *
 * Falls back gracefully if RPCs are unavailable.
 */

export default function SupportWidget() {
  const { user, isApproved } = useAuth();
  // useFeatureFlag fails closed (returns false on error/loading) — safe default
  const supportAssistantEnabled = useFeatureFlag('support_assistant_enabled');
  const [isOpen, setIsOpen] = useState(false);

  // Gate by feature flag + auth + approval.
  // If useFeatureFlag errors (RPC unavailable, network failure), it returns
  // false and the widget is hidden — fail-closed, no broken UI shown to user.
  if (!supportAssistantEnabled || !user || !isApproved) return null;

  const toggleOpen = () => setIsOpen((prev) => !prev);

  return (
    <div className="z-[var(--fc-layer-popover)] flex flex-col items-end" role="region" aria-label="Support widget">
      {isOpen && (
        <div className="mb-3 animate-fade-in-up">
          <SupportPanel onClose={() => setIsOpen(false)} />
        </div>
      )}
      <SupportLauncher onClick={toggleOpen} isOpen={isOpen} />
    </div>
  );
}
