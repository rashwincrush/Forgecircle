/**
 * SandboxTimer — 15-minute countdown timer for the sandbox session.
 *
 * Props:
 *   - expiresAt: ISO string (e.g. "2026-08-02T12:15:00Z") representing session expiry
 *   - onExpire:  callback invoked when the timer reaches 0:00
 *
 * Display: MM:SS format, updates every second.
 * Warning states:
 *   - yellow  at ≤10:00 (sandbox-timer-warning)
 *   - orange  at ≤5:00
 *   - red     at ≤1:00  (sandbox-timer-critical)
 *   - blinking at ≤0:30
 *
 * Test IDs: sandbox-timer, sandbox-timer-warning, sandbox-timer-critical
 */

import React, { useState, useEffect, useCallback, useRef } from 'react';

export default function SandboxTimer({ expiresAt, onExpire }) {
  const expiresAtMs = new Date(expiresAt).getTime();
  const [remainingMs, setRemainingMs] = useState(Math.max(0, expiresAtMs - Date.now()));
  const onExpireRef = useRef(onExpire);
  onExpireRef.current = onExpire;

  useEffect(() => {
    const tick = () => {
      const diff = expiresAtMs - Date.now();
      const clamped = Math.max(0, diff);
      setRemainingMs(clamped);
      if (diff <= 0) {
        onExpireRef.current?.();
        return true; // stop interval
      }
      return false;
    };

    if (!tick()) {
      const interval = setInterval(() => {
        if (tick()) clearInterval(interval);
      }, 1000);
      return () => clearInterval(interval);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [expiresAtMs]);

  const formatTime = useCallback((ms) => {
    const totalSec = Math.floor(ms / 1000);
    const min = Math.floor(totalSec / 60);
    const sec = totalSec % 60;
    return `${min}:${sec.toString().padStart(2, '0')}`;
  }, []);

  const remainingSec = Math.floor(remainingMs / 1000);
  const isCritical = remainingSec <= 60; // ≤1:00
  const isWarning = remainingSec <= 600 && remainingSec > 60; // ≤10:00 and >1:00
  const isOrange = remainingSec <= 300 && remainingSec > 60; // ≤5:00 and >1:00
  const isBlinking = remainingSec <= 30 && remainingSec > 0; // ≤0:30

  // Build className based on warning state
  let timerClass = 'bg-white/10 text-white border border-white/20';
  if (isCritical) {
    timerClass = 'bg-red-600 text-white';
  } else if (isOrange) {
    timerClass = 'bg-orange-500/20 text-orange-300 border border-orange-500/30';
  } else if (isWarning) {
    timerClass = 'bg-amber-500/20 text-amber-300 border border-amber-500/30';
  }

  return (
    <div
      data-testid="sandbox-timer"
      className={`flex items-center gap-2 rounded-lg px-3 py-1.5 text-sm font-mono font-semibold transition-colors ${timerClass} ${
        isBlinking ? 'animate-pulse' : ''
      }`}
      title="Time remaining in sandbox session"
    >
      {isWarning && !isCritical && (
        <span data-testid="sandbox-timer-warning" className="sr-only">
          Warning: less than 10 minutes remaining
        </span>
      )}
      {isCritical && (
        <span data-testid="sandbox-timer-critical" className="sr-only">
          Critical: less than 1 minute remaining
        </span>
      )}
      <svg className="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor">
        <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2}
          d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z" />
      </svg>
      <span>{formatTime(remainingMs)}</span>
    </div>
  );
}
