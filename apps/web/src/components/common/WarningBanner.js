import React, { useState, useEffect } from 'react';
import { ExclamationTriangleIcon } from '@heroicons/react/24/outline';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';

/**
 * WarningBanner - Shows a persistent yellow banner for warned users
 * Displays at the top of the page when user has an active warning (warned_until > NOW())
 * Auto-disappears when warning expires
 */
const WarningBanner = () => {
  const { isWarned, warnedUntil, warningReason } = useAuth();
  const userWarningsEnabled = useFeatureFlag('user_warnings_enabled');
  const [daysRemaining, setDaysRemaining] = useState(null);

  useEffect(() => {
    if (!userWarningsEnabled || !isWarned || !warnedUntil) return;

    const calculateRemaining = () => {
      const now = new Date();
      const until = new Date(warnedUntil);
      const diffMs = until - now;
      if (diffMs <= 0) {
        setDaysRemaining(null);
        return;
      }
      const days = Math.floor(diffMs / (1000 * 60 * 60 * 24));
      const hours = Math.floor((diffMs % (1000 * 60 * 60 * 24)) / (1000 * 60 * 60));
      setDaysRemaining({ days, hours });
    };

    calculateRemaining();
    const interval = setInterval(calculateRemaining, 60000); // update every minute
    return () => clearInterval(interval);
  }, [userWarningsEnabled, isWarned, warnedUntil]);

  if (!userWarningsEnabled || !isWarned) return null;

  const remainingText = daysRemaining
    ? daysRemaining.days > 0
      ? `${daysRemaining.days} day${daysRemaining.days !== 1 ? 's' : ''}, ${daysRemaining.hours} hour${daysRemaining.hours !== 1 ? 's' : ''}`
      : `${daysRemaining.hours} hour${daysRemaining.hours !== 1 ? 's' : ''}`
    : 'soon';

  return (
    <div className="fixed top-0 left-0 right-0 z-50 bg-amber-500 text-white shadow-lg" role="alert" aria-live="polite">
      <div className="max-w-7xl mx-auto px-4 py-3 sm:px-6 lg:px-8">
        <div className="flex items-center justify-between flex-wrap">
          <div className="flex items-center flex-1 min-w-0">
            <span className="flex p-2 rounded-lg bg-amber-600">
              <ExclamationTriangleIcon className="h-6 w-6 text-white" aria-hidden="true" />
            </span>
            <div className="ml-3 font-medium truncate">
              <p className="text-sm sm:text-base">
                <span className="font-bold">You have received a warning.</span>
                {' '}Your messaging and group access is temporarily suspended.
              </p>
              {warningReason && (
                <p className="text-xs sm:text-sm opacity-90 mt-1">
                  Reason: {warningReason}
                </p>
              )}
              <p className="text-xs sm:text-sm opacity-90 mt-0.5">
                This warning will be removed in {remainingText}.
              </p>
            </div>
          </div>
          <div className="flex-shrink-0 mt-2 sm:mt-0 sm:ml-4">
            <a
              href="mailto:support@alumni.com?subject=Warning%20Appeal"
              className="inline-flex items-center px-4 py-2 border border-white rounded-md text-sm font-medium text-white hover:bg-amber-600 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-offset-amber-500 focus:ring-white transition-colors"
            >
              Contact Support
            </a>
          </div>
        </div>
      </div>
    </div>
  );
};

export default WarningBanner;
