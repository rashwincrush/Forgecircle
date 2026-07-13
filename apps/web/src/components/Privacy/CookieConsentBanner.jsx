import React, { useState } from 'react';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';

const STORAGE_KEY = 'alumni_cookie_consent';

const CookieConsentBanner = () => {
  const cookieConsentEnabled = useFeatureFlag('cookie_consent_enabled');
  const [dismissed, setDismissed] = useState(
    () => localStorage.getItem(STORAGE_KEY) !== null
  );

  if (!cookieConsentEnabled || dismissed) return null;

  const handleAccept = () => {
    localStorage.setItem(STORAGE_KEY, 'accepted');
    setDismissed(true);
  };

  const handleDecline = () => {
    localStorage.setItem(STORAGE_KEY, 'declined');
    setDismissed(true);
  };

  return (
    <div
      role="dialog"
      aria-label="Cookie consent"
      aria-live="polite"
      className="fixed bottom-0 left-0 right-0 z-[var(--fc-layer-popover)] bg-white border-t border-gray-200 shadow-lg"
    >
      <div className="max-w-7xl mx-auto px-4 py-4 sm:px-6 lg:px-8">
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
          <p className="text-sm text-gray-700 flex-1">
            We use essential cookies to keep the platform secure and working. With your
            consent, we also use analytics cookies to improve your experience.{' '}
            <a
              href="/privacy-policy"
              className="underline text-ocean-600 hover:text-ocean-700 focus:outline-none focus:ring-2 focus:ring-ocean-500 rounded"
            >
              Privacy Policy
            </a>
          </p>
          <div className="flex gap-3 flex-shrink-0">
            <button
              onClick={handleDecline}
              className="px-4 py-2 text-sm font-medium text-gray-700 bg-white border border-gray-300 rounded-md hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-ocean-500 transition-colors"
            >
              Decline
            </button>
            <button
              onClick={handleAccept}
              className="px-4 py-2 text-sm font-medium text-white bg-ocean-600 border border-transparent rounded-md hover:bg-ocean-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-ocean-500 transition-colors"
            >
              Accept All
            </button>
          </div>
        </div>
      </div>
    </div>
  );
};

export default CookieConsentBanner;
