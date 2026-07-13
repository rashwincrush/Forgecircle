import React, { useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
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
  const [isOpen, setIsOpen] = useState(false);

  // Gate by auth + approval. If user is not approved, hide widget entirely.
  if (!user || !isApproved) return null;

  // Graceful fallback: if the RPC migration hasn't been applied, this isn't fatal.
  // We just show the widget; individual tabs handle their own errors.
  // The legacy FeedbackWidget still exists as a separate component for full fallback.

  const toggleOpen = () => setIsOpen((prev) => !prev);

  return (
    <div className="fixed bottom-4 right-4 z-[var(--fc-layer-popover)] flex flex-col items-end">
      {isOpen && (
        <div className="mb-3 animate-fade-in-up">
          <SupportPanel onClose={() => setIsOpen(false)} />
        </div>
      )}
      <SupportLauncher onClick={toggleOpen} isOpen={isOpen} />
    </div>
  );
}
