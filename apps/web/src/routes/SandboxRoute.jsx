/**
 * SandboxRoute — Route guard for the /sandbox path.
 *
 * Public (no auth required) but requires a `session` query parameter.
 * If no session param is present, redirects to /explore.
 *
 * Usage in routes:
 *   <Route path="/sandbox" element={<SandboxRoute />} />
 */

import React, { lazy, Suspense } from 'react';
import { Navigate, useSearchParams } from 'react-router-dom';

const SandboxPage = lazy(() => import('../components/Explore/SandboxPage'));

export default function SandboxRoute() {
  const [searchParams] = useSearchParams();
  const sessionId = searchParams.get('session');

  // Require a session param — redirect to /explore if missing
  if (!sessionId) {
    return <Navigate to="/explore" replace />;
  }

  return (
    <Suspense
      fallback={
        <div className="flex items-center justify-center min-h-screen">
          <div className="spinner spinner-lg" aria-hidden="true" />
        </div>
      }
    >
      <SandboxPage sessionData={{ session_id: sessionId }} />
    </Suspense>
  );
}
