/**
 * LoggedOut — Dedicated logout confirmation page.
 *
 * Shows after a user signs out. Provides:
 * - Warm "See you soon" confirmation (mirrors "Welcome back" on Login)
 * - Explicit session-ended message (NIST SC-23(2) compliance)
 * - Quick "Log Back In" button
 * - Shared device security guidance (important for college students on lab/library computers)
 *
 * Uses AuthLayout for visual consistency with the rest of the auth flow.
 */
import React from 'react';
import { Link } from 'react-router-dom';
import { ArrowRightIcon } from '@heroicons/react/24/solid';
import AuthLayout from './AuthLayout';
import './authV2.css';

const LoggedOut = () => {
  return (
    <AuthLayout
      tagline="Your alumni community is always here when you need it."
      showFlow={false}
      maxWidth={520}
    >
      <div className="text-center">
        {/* Wave emoji as a warm visual cue */}
        <div className="text-5xl mb-4" aria-hidden="true">👋</div>

        <h1>See you soon!</h1>
        <p className="auth-v2-subtitle mt-2">
          You've been securely signed out of your ForgeCircle account.
        </p>

        <div
          className="auth-v2-alert auth-v2-alert-success mt-6 text-left"
          role="status"
          aria-live="polite"
        >
          <span className="auth-v2-alert-icon">{'\u2713'}</span>
          <span>
            Thank you for being part of the ForgeCircle community.
            Your session has been ended and all session data has been cleared.
          </span>
        </div>

        {/* Log Back In — primary CTA */}
        <Link
          to="/login"
          className="auth-v2-btn-primary mt-6 inline-flex items-center justify-center gap-2 no-underline"
          style={{ display: 'flex', textDecoration: 'none' }}
        >
          <span>Log Back In</span>
          <ArrowRightIcon className="w-4 h-4" />
        </Link>

        {/* Shared device guidance — important for college students on lab/library computers */}
        <div
          className="mt-6 p-3 rounded-lg text-xs text-left"
          style={{
            background: 'var(--fc-surface-soft, #F1F5F9)',
            border: '1px solid var(--fc-border, #E2E8F0)',
            color: 'var(--fc-text-muted, #64748B)',
          }}
        >
          <strong>On a shared device?</strong> Please close this browser tab
          to ensure no cached data remains on this computer.
        </div>

        {/* Secondary links */}
        <div className="mt-4 text-sm">
          <Link to="/" className="auth-v2-link">Go to homepage</Link>
        </div>
      </div>
    </AuthLayout>
  );
};

export default LoggedOut;
