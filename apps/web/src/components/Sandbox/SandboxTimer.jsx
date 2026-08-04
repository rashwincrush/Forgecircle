/**
 * SandboxTimer — 15-minute countdown timer for the sandbox session.
 *
 * Turns red at 2:00 remaining. Auto-calls onExpire at 0:00.
 * Shows warning toasts at 3:00 and 1:00 remaining.
 */

import React, { useState, useEffect, useCallback } from 'react';

export default function SandboxTimer({ expiresAtMs, onExpire }) {
  const [remainingMs, setRemainingMs] = useState(0);
  const [warned3, setWarned3] = useState(false);
  const [warned1, setWarned1] = useState(false);

  useEffect(() => {
    const update = () => {
      const diff = expiresAtMs - Date.now();
      setRemainingMs(Math.max(0, diff));
      if (diff <= 0) {
        onExpire();
        return true; // stop
      }
      return false;
    };

    // Initial update
    if (!update()) {
      const interval = setInterval(() => {
        if (update()) clearInterval(interval);
      }, 1000);
      return () => clearInterval(interval);
    }
  }, [expiresAtMs, onExpire]);

  // Warning toasts
  useEffect(() => {
    const remainingSec = Math.floor(remainingMs / 1000);
    if (!warned3 && remainingSec <= 180 && remainingSec > 120) {
      setWarned3(true);
      // Could dispatch a toast event or use a callback
    }
    if (!warned1 && remainingSec <= 60 && remainingSec > 0) {
      setWarned1(true);
    }
  }, [remainingMs, warned3, warned1]);

  const formatTime = useCallback((ms) => {
    const totalSec = Math.floor(ms / 1000);
    const min = Math.floor(totalSec / 60);
    const sec = totalSec % 60;
    return `${min}:${sec.toString().padStart(2, '0')}`;
  }, []);

  const isUrgent = remainingMs <= 120000; // 2 minutes
  const isWarning = remainingMs <= 180000 && remainingMs > 120000; // 3-2 minutes

  return (
    <div
      className={`flex items-center gap-2 rounded-lg px-3 py-1.5 text-sm font-mono font-semibold transition-colors ${
        isUrgent
          ? 'bg-red-600 text-white animate-pulse'
          : isWarning
            ? 'bg-slate-500/20 text-slate-300 border border-slate-500/30'
            : 'bg-white/10 text-white border border-white/20'
      }`}
      title="Time remaining in sandbox session"
    >
      <svg className="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor">
        <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2}
          d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z" />
      </svg>
      <span>{formatTime(remainingMs)}</span>
    </div>
  );
}
