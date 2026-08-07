/**
 * SandboxTimer — V3-styled countdown timer.
 * Uses sandbox-control-timer classes from sandbox-v3.css.
 * Monochrome design — no dark navy, no muddy colors.
 */

import React, { useState, useEffect, useCallback } from 'react';
import { ClockIcon } from '@heroicons/react/24/outline';
import './sandbox-v3.css';

export default function SandboxTimer({ expiresAtMs, onExpire }) {
  const [remainingMs, setRemainingMs] = useState(0);

  useEffect(() => {
    const update = () => {
      const diff = expiresAtMs - Date.now();
      setRemainingMs(Math.max(0, diff));
      if (diff <= 0) {
        onExpire();
        return true;
      }
      return false;
    };

    if (!update()) {
      const interval = setInterval(() => {
        if (update()) clearInterval(interval);
      }, 1000);
      return () => clearInterval(interval);
    }
  }, [expiresAtMs, onExpire]);

  const formatTime = useCallback((ms) => {
    const totalSec = Math.floor(ms / 1000);
    const min = Math.floor(totalSec / 60);
    const sec = totalSec % 60;
    return `${min}:${sec.toString().padStart(2, '0')}`;
  }, []);

  const isUrgent = remainingMs <= 120000;
  const isWarning = remainingMs <= 180000 && remainingMs > 120000;

  return (
    <div
      className={`sandbox-control sandbox-control-timer ${isUrgent ? 'urgent bg-red-600' : isWarning ? 'warning' : ''}`}
      title="Time remaining in sandbox session"
    >
      <ClockIcon className="w-4 h-4" />
      <span>{formatTime(remainingMs)}</span>
    </div>
  );
}
