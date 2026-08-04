import React, { useState } from 'react';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import { logCookieConsent } from '../../api/privacy';
import logger from '../../utils/logger';

const STORAGE_KEY = 'alumni_cookie_consent';
const CONSENT_VERSION = '1.0.0';
const POLICY_VERSION = '1.0.0';

const getOrCreateAnonymousSessionId = () => {
  const KEY = 'alumni_anonymous_session_id';
  let id = localStorage.getItem(KEY);
  if (!id) {
    id = crypto.randomUUID();
    localStorage.setItem(KEY, id);
  }
  return id;
};

const CookieConsentBanner = () => {
  const cookieConsentEnabled = useFeatureFlag('cookie_consent_enabled');
  const [dismissed, setDismissed] = useState(
    () => localStorage.getItem(STORAGE_KEY) !== null
  );

  if (!cookieConsentEnabled || dismissed) return null;

  const handleAccept = () => {
    localStorage.setItem(STORAGE_KEY, 'accepted');
    setDismissed(true);
    // Fire-and-forget — don't block UI on consent logging
    logCookieConsent({
      anonymousSessionId: getOrCreateAnonymousSessionId(),
      consentVersion: CONSENT_VERSION,
      policyVersion: POLICY_VERSION,
      categoriesAccepted: ['essential', 'analytics'],
      categoriesRejected: [],
    }).catch((err) => logger.warn('Failed to log cookie consent (accept):', err));
  };

  const handleDecline = () => {
    localStorage.setItem(STORAGE_KEY, 'declined');
    setDismissed(true);
    // Fire-and-forget — don't block UI on consent logging
    logCookieConsent({
      anonymousSessionId: getOrCreateAnonymousSessionId(),
      consentVersion: CONSENT_VERSION,
      policyVersion: POLICY_VERSION,
      categoriesAccepted: ['essential'],
      categoriesRejected: ['analytics'],
    }).catch((err) => logger.warn('Failed to log cookie consent (decline):', err));
  };

  return (
    <div
      role="dialog"
      aria-label="Cookie consent"
      aria-live="polite"
      className="fixed bottom-0 left-0 right-0 z-[var(--fc-layer-popover)] bg-white border-t border-gray-200 shadow-lg"
      style={{ maxHeight: '12vh', overflowY: 'auto' }}
    >
      <div className="max-w-7xl mx-auto px-4 py-2 sm:px-6 lg:px-8">
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2">
          <p className="text-xs text-gray-800 flex-1">
            We use essential cookies for security. Analytics cookies require consent.{' '}
            <a
              href="/privacy-policy"
              className="underline text-ocean-600 hover:text-ocean-700 focus:outline-none focus:ring-2 focus:ring-ocean-500 rounded whitespace-nowrap"
            >
              Privacy Policy
            </a>
          </p>
          <div className="flex gap-2 flex-shrink-0">
            <button
              onClick={handleDecline}
              className="px-3 py-1.5 text-xs font-medium text-gray-800 bg-white border border-gray-300 rounded-md hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-1 focus:ring-ocean-500 transition-colors"
            >
              Decline
            </button>
            <button
              onClick={handleAccept}
              className="px-3 py-1.5 text-xs font-medium text-white bg-ocean-600 border border-transparent rounded-md hover:bg-ocean-700 focus:outline-none focus:ring-2 focus:ring-offset-1 focus:ring-ocean-500 transition-colors"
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
