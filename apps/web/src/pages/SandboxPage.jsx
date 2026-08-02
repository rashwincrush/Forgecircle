/**
 * SandboxPage — The 15-minute sandbox experience shell.
 *
 * This is the main container for the sandbox exploration. It includes:
 *   - Top bar with role switcher, language switcher, countdown timer, security icon
 *   - Sidebar with active features + locked "Crown Jewels"
 *   - Main content area that switches between features
 *   - Guided tour overlay
 *   - Session end screen when timer hits 0
 *
 * The sandbox uses seeded data from sandbox_seed_data table, displayed
 * in simple read-only views (not the full production components).
 */

import React, { useState, useEffect, useCallback, useMemo } from 'react';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { useTranslation } from 'react-i18next';
import SandboxTimer from '../components/Sandbox/SandboxTimer';
import SandboxSidebar from '../components/Sandbox/SandboxSidebar';
import SandboxContent from '../components/Sandbox/SandboxContent';
import GuidedTour from '../components/Sandbox/GuidedTour';
import SessionEndScreen from '../components/Sandbox/SessionEndScreen';
import SecurityPanel from '../components/Sandbox/SecurityPanel';
import RoleSwitcher from '../components/Sandbox/RoleSwitcher';
import SandboxLanguageSwitcher from '../components/Sandbox/SandboxLanguageSwitcher';

export default function SandboxPage({ sessionData, leadData, onSessionEnd }) {
  const { i18n } = useTranslation();
  const [activeFeature, setActiveFeature] = useState('dashboard');
  const [activeRole, setActiveRole] = useState('institute_owner');
  const [activeLocale, setActiveLocale] = useState('en');
  const [seedData, setSeedData] = useState(null);
  const [showSecurityPanel, setShowSecurityPanel] = useState(false);
  const [showEndScreen, setShowEndScreen] = useState(false);
  const [tourStep, setTourStep] = useState(0);
  const [showTour, setShowTour] = useState(true);
  const [sessionExpired, setSessionExpired] = useState(false);

  const { session_token, tenant_id, expires_at, discipline } = sessionData;

  // Fetch seed data for the selected discipline + locale
  const fetchSeedData = useCallback(async (disc, locale) => {
    try {
      // Use the SECURITY DEFINER RPC — seed data is non-sensitive demo data
      // and the table itself is admin-only via RLS.
      const { data, error } = await supabase.rpc('get_sandbox_seed_data', {
        p_discipline: disc,
        p_locale: locale,
      });

      if (error) throw error;

      if (data) {
        setSeedData(data);
      } else {
        // No seed data at all — use empty arrays
        setSeedData({
          alumni_data: [],
          events_data: [],
          jobs_data: [],
          mentorship_data: [],
          news_data: [],
        });
      }
    } catch (err) {
      logger.error('Failed to fetch seed data:', err);
      setSeedData({
        alumni_data: [],
        events_data: [],
        jobs_data: [],
        mentorship_data: [],
        news_data: [],
      });
    }
  }, []);

  // Load seed data on mount and when locale changes
  useEffect(() => {
    fetchSeedData(discipline, activeLocale);
  }, [discipline, activeLocale, fetchSeedData]);

  // Track session activity in the database
  const trackSessionActivity = useCallback(
    async (field, value) => {
      try {
        const { error } = await supabase.rpc('track_sandbox_activity', {
          p_session_token: session_token,
          p_field: field,
          p_value: value,
        });
        if (error) logger.warn('Failed to track sandbox activity:', error);
      } catch (err) {
        // Non-critical — don't block the UX
        logger.warn('Activity tracking error:', err);
      }
    },
    [session_token]
  );

  // Handle language switch
  const handleLanguageSwitch = useCallback(
    (locale) => {
      if (locale === activeLocale) return;
      setActiveLocale(locale);
      i18n.changeLanguage(locale).catch((err) => {
        logger.warn('Failed to change i18n language:', err);
      });
      trackSessionActivity('languages_tried', locale);
    },
    [activeLocale, i18n, trackSessionActivity]
  );

  // Handle role switch
  const handleRoleSwitch = useCallback(
    (role) => {
      if (role === activeRole) return;
      setActiveRole(role);
      trackSessionActivity('roles_tried', role);
      setActiveFeature('dashboard');
    },
    [activeRole, trackSessionActivity]
  );

  // Track page visits
  useEffect(() => {
    trackSessionActivity('pages_visited', activeFeature);
  }, [activeFeature, trackSessionActivity]);

  // Handle session expiration
  const handleSessionExpire = useCallback(async () => {
    logger.info('Sandbox session expired', { session_token });
    setSessionExpired(true);
    setShowEndScreen(true);
    setShowTour(false);
    try {
      await supabase.rpc('end_sandbox_session', { p_session_token: session_token });
    } catch (err) {
      logger.error('Failed to end sandbox session:', err);
    }
  }, [session_token]);

  // Handle user-initiated session end
  const handleEndEarly = useCallback(() => {
    setShowEndScreen(true);
    setShowTour(false);
  }, []);

  // Handle final exit (from end screen)
  const handleExit = useCallback(() => {
    if (!sessionExpired) {
      supabase
        .rpc('end_sandbox_session', { p_session_token: session_token })
        .catch((err) => logger.error('Failed to end session on exit:', err));
    }
    onSessionEnd();
  }, [sessionExpired, session_token, onSessionEnd]);

  // Format timer from expires_at
  const expiresAtMs = useMemo(() => {
    return new Date(expires_at).getTime();
  }, [expires_at]);

  if (showEndScreen) {
    return (
      <SessionEndScreen
        sessionData={sessionData}
        leadData={leadData}
        rolesTried={[activeRole]}
        languagesTried={[activeLocale]}
        onExit={handleExit}
      />
    );
  }

  return (
    <div className="min-h-screen bg-gray-50 flex flex-col">
      {/* Top Bar */}
      <header className="bg-[#111b2e] text-white px-4 py-3 flex items-center justify-between gap-4 sticky top-0 z-40">
        {/* Left: Logo + Badge */}
        <div className="flex items-center gap-3">
          <div className="h-8 w-8 rounded-lg bg-blue-600 flex items-center justify-center text-white font-bold text-sm">
            FC
          </div>
          <div className="hidden sm:block">
            <p className="text-sm font-semibold">ForgeCircle Sandbox</p>
            <p className="text-xs text-gray-400">This is the real product, not a demo video</p>
          </div>
        </div>

        {/* Center: Role Switcher + Language Switcher */}
        <div className="flex items-center gap-2">
          <RoleSwitcher activeRole={activeRole} onRoleChange={handleRoleSwitch} />
          <SandboxLanguageSwitcher activeLocale={activeLocale} onLocaleChange={handleLanguageSwitch} />
        </div>

        {/* Right: Timer + Security + End */}
        <div className="flex items-center gap-3">
          <SandboxTimer expiresAtMs={expiresAtMs} onExpire={handleSessionExpire} />

          <button
            onClick={() => setShowSecurityPanel(true)}
            className="rounded-lg bg-white/10 border border-white/20 p-1.5 text-white hover:bg-white/20 transition-colors"
            title="Security & Trust"
          >
            <svg className="h-5 w-5" fill="none" viewBox="0 0 24 24" stroke="currentColor">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2}
                d="M12 15v2m-6 4h12a2 2 0 002-2v-6a2 2 0 00-2-2H6a2 2 0 00-2 2v6a2 2 0 002 2zm10-10V7a4 4 0 00-8 0v4h8z" />
            </svg>
          </button>

          <button
            onClick={handleEndEarly}
            className="rounded-lg bg-red-600/80 hover:bg-red-600 px-3 py-1.5 text-sm font-medium text-white transition-colors"
          >
            End Session
          </button>
        </div>
      </header>

      {/* Main Layout: Sidebar + Content */}
      <div className="flex flex-1 overflow-hidden">
        <SandboxSidebar
          activeFeature={activeFeature}
          onSelectFeature={setActiveFeature}
          activeRole={activeRole}
        />

        <main className="flex-1 overflow-y-auto">
          <SandboxContent
            activeFeature={activeFeature}
            seedData={seedData}
            activeRole={activeRole}
            activeLocale={activeLocale}
            discipline={discipline}
            sessionToken={session_token}
            onTrackActivity={trackSessionActivity}
          />
        </main>
      </div>

      {/* Guided Tour Overlay */}
      {showTour && (
        <GuidedTour
          step={tourStep}
          onNext={() => setTourStep((s) => s + 1)}
          onSkip={() => setShowTour(false)}
          onComplete={() => setShowTour(false)}
          onNavigateFeature={setActiveFeature}
          onOpenSecurity={() => setShowSecurityPanel(true)}
          onSwitchLanguage={() => {
            // Cycle to next unlocked language for demo
            const langs = ['en', 'hi', 'ta', 'bn', 'ar'];
            const idx = langs.indexOf(activeLocale);
            const next = langs[(idx + 1) % langs.length];
            handleLanguageSwitch(next);
          }}
          onSwitchRole={() => {
            // Cycle to next role for demo
            const roles = ['institute_owner', 'alumni_coordinator', 'faculty', 'alumni', 'student'];
            const idx = roles.indexOf(activeRole);
            const next = roles[(idx + 1) % roles.length];
            handleRoleSwitch(next);
          }}
          totalSteps={10}
        />
      )}

      {/* Security Panel (slide-out) */}
      {showSecurityPanel && (
        <SecurityPanel
          onClose={() => setShowSecurityPanel(false)}
          leadData={{ ...leadData, sandboxTenantId: tenant_id }}
        />
      )}
    </div>
  );
}
