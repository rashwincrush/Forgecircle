/**
 * SandboxPage — The 15-minute sandbox experience shell.
 *
 * NOW REPLICATES THE REAL V3 DASHBOARD DESIGN:
 *   - Light monochrome theme (no dark navy header)
 *   - Floating sidebar with 24px radius, #f8fafc background
 *   - Pure black accent (#0f172a)
 *   - Plus Jakarta Sans font
 *   - V3 stat cards with monochrome icons
 *   - Same layout grid as v3-dashboard-shell
 *
 * This ensures prospects see exactly what the real product looks like.
 */

import React, { useState, useEffect, useCallback, useMemo } from 'react';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { useTranslation } from 'react-i18next';
import { ShieldCheckIcon } from '@heroicons/react/24/outline';
import { ErrorBoundary } from '../components/shared/ErrorBoundary';
import SandboxTimer from '../components/Sandbox/SandboxTimer';
import SandboxSidebar from '../components/Sandbox/SandboxSidebar';
import SandboxContent from '../components/Sandbox/SandboxContent';
import GuidedTour from '../components/Sandbox/GuidedTour';
import SessionEndScreen from '../components/Sandbox/SessionEndScreen';
import SecurityPanel from '../components/Sandbox/SecurityPanel';
import RoleSwitcher from '../components/Sandbox/RoleSwitcher';
import SandboxLanguageSwitcher from '../components/Sandbox/SandboxLanguageSwitcher';
import '../components/Sandbox/sandbox-v3.css';

// Map canonical roles to i18n subtitle keys
const ROLE_SUBTITLE_MAP = {
  institute_owner: 'adminSubtitle',
  admin: 'adminSubtitle',
  placement_officer: 'placementSubtitle',
  alumni: 'alumniSubtitle',
  student: 'studentSubtitle',
  employer: 'employerSubtitle',
};

export default function SandboxPage({ sessionData, leadData, onSessionEnd }) {
  const { i18n, t } = useTranslation();
  const [activeFeature, setActiveFeature] = useState('dashboard');
  const [activeRole, setActiveRole] = useState('institute_owner'); // canonical role from roleLabels.js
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
      const { data, error } = await supabase.rpc('get_sandbox_seed_data', {
        p_discipline: disc,
        p_locale: locale,
      });
      if (error) throw error;
      if (data) {
        setSeedData(data);
      } else {
        setSeedData({
          alumni_data: [],
          events_data: [],
          jobs_data: [],
          mentorship_data: [],
          news_data: [],
          groups_data: [],
          contributions_data: [],
          company_data: [],
          placement_data: [],
          admin_data: [],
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
        groups_data: [],
        contributions_data: [],
        company_data: [],
        placement_data: [],
        admin_data: [],
      });
    }
  }, []);

  useEffect(() => {
    fetchSeedData(discipline, activeLocale);
  }, [discipline, activeLocale, fetchSeedData]);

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
        logger.warn('Activity tracking error:', err);
      }
    },
    [session_token]
  );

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

  const handleRoleSwitch = useCallback(
    (role) => {
      if (role === activeRole) return;
      setActiveRole(role);
      trackSessionActivity('roles_tried', role);
      setActiveFeature('dashboard');
    },
    [activeRole, trackSessionActivity]
  );

  useEffect(() => {
    trackSessionActivity('pages_visited', activeFeature);
  }, [activeFeature, trackSessionActivity]);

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

  const handleEndEarly = useCallback(() => {
    setShowEndScreen(true);
    setShowTour(false);
  }, []);

  const handleExit = useCallback(() => {
    if (!sessionExpired) {
      supabase
        .rpc('end_sandbox_session', { p_session_token: session_token })
        .catch((err) => logger.error('Failed to end session on exit:', err));
    }
    onSessionEnd();
  }, [sessionExpired, session_token, onSessionEnd]);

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
    <div className="sandbox-shell" role="document" data-testid="sandbox-shell">
      {/* Floating Sidebar — mirrors v3-sidebar */}
      <SandboxSidebar
        key={activeRole}
        activeFeature={activeFeature}
        onSelectFeature={setActiveFeature}
        activeRole={activeRole}
      />

      {/* Right Column: Header + Main — mirrors v3-dashboard-right */}
      <div className="sandbox-right">
        {/* Header — light, not dark (mirrors app-v2-header) */}
        <header className="sandbox-header" role="banner">
          <div className="sandbox-header-left">
            <div>
              <div className="sandbox-header-title">{t('sandbox.header.title')}</div>
              <div className="sandbox-header-subtitle">
                {t(`sandbox.dashboard.${ROLE_SUBTITLE_MAP[activeRole] || 'adminSubtitle'}`)}
              </div>
            </div>
          </div>
          <div className="sandbox-header-right">
            <RoleSwitcher activeRole={activeRole} onRoleChange={handleRoleSwitch} />
            <SandboxLanguageSwitcher activeLocale={activeLocale} onLocaleChange={handleLanguageSwitch} />
            <SandboxTimer expiresAtMs={expiresAtMs} onExpire={handleSessionExpire} />
            <button
              onClick={() => setShowSecurityPanel(true)}
              className="sandbox-control"
              title={t('sandbox.header.security')}
              aria-label={t('sandbox.header.security')}
            >
              <ShieldCheckIcon className="w-4 h-4" />
            </button>
            <button
              onClick={handleEndEarly}
              className="sandbox-control sandbox-control-end"
            >
              {t('sandbox.header.endSession')}
            </button>
          </div>
        </header>

        {/* Main Content — mirrors v3-dashboard-main */}
        <main className="sandbox-main" role="main" aria-label="Sandbox content">
          <ErrorBoundary>
          <SandboxContent
            activeFeature={activeFeature}
            seedData={seedData}
            activeRole={activeRole}
            activeLocale={activeLocale}
            discipline={discipline}
            sessionToken={session_token}
            onTrackActivity={trackSessionActivity}
          />
          </ErrorBoundary>
        </main>
      </div>

      {/* Guided Tour Overlay */}
      {showTour && (
        <GuidedTour
          step={tourStep}
          onNext={() => setTourStep((s) => s + 1)}
          onBack={() => setTourStep((s) => Math.max(0, s - 1))}
          onSkip={() => setShowTour(false)}
          onComplete={() => setShowTour(false)}
          onNavigateFeature={setActiveFeature}
          onOpenSecurity={() => setShowSecurityPanel(true)}
          onSwitchLanguage={() => {
            const langs = ['en', 'hi', 'ta', 'bn', 'ar'];
            const idx = langs.indexOf(activeLocale);
            const next = langs[(idx + 1) % langs.length];
            handleLanguageSwitch(next);
          }}
          onSwitchRole={() => {
            const roles = ['institute_owner', 'admin', 'placement_officer', 'alumni', 'student', 'employer'];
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
