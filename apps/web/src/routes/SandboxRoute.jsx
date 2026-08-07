/**
 * SandboxRoute — Route guard for the /sandbox path.
 *
 * Public (no auth required) but requires a `session` query parameter.
 * Loads session data from the database via get_sandbox_session RPC,
 * then renders the REAL SandboxPage (not the placeholder).
 *
 * Handles 4 states:
 *   - loading: Fetching session data from DB
 *   - not-found: Session token doesn't exist
 *   - expired: Session has expired or is no longer active
 *   - active: Session is valid → render SandboxPage with full session data
 *
 * Usage in routes:
 *   <Route path="/sandbox" element={<SandboxRoute />} />
 */

import React, { useState, useEffect, lazy, Suspense } from 'react';
import { Navigate, useSearchParams, Link } from 'react-router-dom';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { useTranslation } from 'react-i18next';
import { ClockIcon, MagnifyingGlassIcon } from '@heroicons/react/24/outline';

const SandboxPage = lazy(() => import('../pages/SandboxPage'));

export default function SandboxRoute() {
  const { t } = useTranslation();
  const [searchParams] = useSearchParams();
  const sessionToken = searchParams.get('session');

  const [state, setState] = useState('loading'); // loading | not-found | expired | active
  const [sessionData, setSessionData] = useState(null);
  const [leadData, setLeadData] = useState(null);

  useEffect(() => {
    if (!sessionToken) return;

    let cancelled = false;

    const loadSession = async () => {
      try {
        const { data, error } = await supabase.rpc('get_sandbox_session', {
          p_session_token: sessionToken,
        });

        if (cancelled) return;

        if (error) {
          logger.error('Failed to load sandbox session:', error);
          setState('not-found');
          return;
        }

        if (!data || !data.found) {
          setState(data?.reason?.includes('expired') ? 'expired' : 'not-found');
          return;
        }

        setSessionData({
          session_token: data.session_token,
          session_id: data.session_id,
          tenant_id: data.tenant_id,
          expires_at: data.expires_at,
          discipline: data.discipline,
        });
        setLeadData(data.lead);
        setState('active');
      } catch (err) {
        if (cancelled) return;
        logger.error('Sandbox session load error:', err);
        setState('not-found');
      }
    };

    loadSession();

    return () => {
      cancelled = true;
    };
  }, [sessionToken]);

  // Require a session param — redirect to /explore if missing
  if (!sessionToken) {
    return <Navigate to="/explore" replace />;
  }

  if (state === 'loading') {
    return (
      <div className="flex items-center justify-center min-h-screen bg-gray-50">
        <div className="text-center">
          <div className="spinner spinner-lg mx-auto mb-4" aria-hidden="true" />
          <p className="text-gray-500 text-sm">{t('sandbox.route.loading')}</p>
        </div>
      </div>
    );
  }

  if (state === 'not-found' || state === 'expired') {
    return (
      <div className="min-h-screen bg-gradient-to-b from-slate-50 to-white flex items-center justify-center px-4" role="document">
        <div className="max-w-md w-full rounded-2xl border border-gray-200 bg-white p-8 text-center shadow-lg" role="alertdialog" aria-labelledby="session-error-title" aria-describedby="session-error-desc">
          <div className="mb-4 flex justify-center">
            {state === 'expired'
              ? <ClockIcon className="w-12 h-12" style={{ color: 'var(--fc-text-muted)' }} />
              : <MagnifyingGlassIcon className="w-12 h-12" style={{ color: 'var(--fc-text-muted)' }} />}
          </div>
          <h1 id="session-error-title" className="text-2xl font-bold text-gray-900 mb-2">
            {state === 'expired' ? t('sandbox.route.sessionExpired') : t('sandbox.route.sessionNotFound')}
          </h1>
          <p id="session-error-desc" className="text-gray-600 mb-6">
            {state === 'expired'
              ? t('sandbox.route.expiredDesc')
              : t('sandbox.route.notFoundDesc')}
          </p>
          <Link
            to="/explore"
            className="inline-block rounded-xl bg-blue-600 px-6 py-3 text-sm font-semibold text-white hover:bg-blue-700 transition-colors"
          >
            {t('sandbox.route.startNew')}
          </Link>
        </div>
      </div>
    );
  }

  return (
    <Suspense
      fallback={
        <div className="flex items-center justify-center min-h-screen">
          <div className="spinner spinner-lg" aria-hidden="true" />
        </div>
      }
    >
      <SandboxPage
        sessionData={sessionData}
        leadData={leadData}
        onSessionEnd={() => {
          // Navigate back to /explore when session ends
          window.location.href = '/explore';
        }}
      />
    </Suspense>
  );
}
