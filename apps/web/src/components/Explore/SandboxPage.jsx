/**
 * SandboxPage — The 15-minute sandbox experience shell.
 *
 * Layout:
 *   - Top bar: logo, "Sandbox Mode" badge, 15-min countdown timer, "Exit Sandbox" button
 *   - Sidebar: navigation (Dashboard, Directory, Jobs, Events, Mentorship, Groups, Analytics)
 *   - Main content area: switches between sandbox views (tab switching)
 *
 * Each sidebar item navigates to a sandbox view within the same page.
 *
 * Test IDs: sandbox-shell, sandbox-sidebar, sandbox-timer, sandbox-exit
 */

import React, { useState, useMemo, useCallback } from 'react';
import { useSearchParams } from 'react-router-dom';
import SandboxTimer from './SandboxTimer';
import GuidedTour from './GuidedTour';
import SessionEndScreen from './SessionEndScreen';

const SIDEBAR_ITEMS = [
  { key: 'dashboard', label: 'Dashboard', icon: '📊' },
  { key: 'directory', label: 'Directory', icon: '🎓' },
  { key: 'jobs', label: 'Jobs', icon: '💼' },
  { key: 'events', label: 'Events', icon: '📅' },
  { key: 'mentorship', label: 'Mentorship', icon: '🤝' },
  { key: 'groups', label: 'Groups', icon: '👥' },
  { key: 'analytics', label: 'Analytics', icon: '📈' },
];

// Simple placeholder content for each sandbox view
const VIEW_CONTENT = {
  dashboard: {
    title: 'Dashboard',
    description: 'Overview of your alumni engagement platform.',
    items: [
      { label: 'Total Alumni', value: '10,247' },
      { label: 'Active This Month', value: '3,891' },
      { label: 'Upcoming Events', value: '12' },
      { label: 'Open Jobs', value: '47' },
    ],
  },
  directory: {
    title: 'Alumni Directory',
    description: 'Browse and search alumni profiles.',
    items: [
      { label: 'Total Profiles', value: '10,247' },
      { label: 'With Photos', value: '8,103' },
      { label: 'Verified Emails', value: '9,821' },
    ],
  },
  jobs: {
    title: 'Jobs',
    description: 'Job postings and application tracking.',
    items: [
      { label: 'Open Positions', value: '47' },
      { label: 'Total Applications', value: '312' },
      { label: 'Alumni Referrals', value: '89' },
    ],
  },
  events: {
    title: 'Events',
    description: 'Manage alumni events and reunions.',
    items: [
      { label: 'Upcoming Events', value: '12' },
      { label: 'Total RSVPs', value: '847' },
      { label: 'Past Events', value: '156' },
    ],
  },
  mentorship: {
    title: 'Mentorship',
    description: 'Connect alumni mentors with students.',
    items: [
      { label: 'Active Mentors', value: '124' },
      { label: 'Mentees Matched', value: '389' },
      { label: 'Sessions This Month', value: '67' },
    ],
  },
  groups: {
    title: 'Groups',
    description: 'Alumni groups by year, department, or interest.',
    items: [
      { label: 'Total Groups', value: '43' },
      { label: 'Active Members', value: '2,891' },
      { label: 'New This Month', value: '7' },
    ],
  },
  analytics: {
    title: 'Analytics',
    description: 'Engagement metrics and insights.',
    items: [
      { label: 'Engagement Rate', value: '38%' },
      { label: 'Avg. Session Time', value: '12 min' },
      { label: 'Monthly Active', value: '3,891' },
    ],
  },
};

export default function SandboxPage({ sessionData, onSessionEnd }) {
  const [searchParams] = useSearchParams();
  const sessionId = searchParams.get('session') || sessionData?.session_id || sessionData?.session_token;

  // Calculate expiry: 15 minutes from now if no session data, or from session data
  const expiresAt = useMemo(() => {
    if (sessionData?.expires_at) return sessionData.expires_at;
    return new Date(Date.now() + 15 * 60 * 1000).toISOString();
  }, [sessionData]);

  const [activeView, setActiveView] = useState('dashboard');
  const [tourStep, setTourStep] = useState(0);
  const [showTour, setShowTour] = useState(true);
  const [showEndScreen, setShowEndScreen] = useState(false);

  const handleExpire = useCallback(() => {
    setShowEndScreen(true);
    setShowTour(false);
  }, []);

  const handleExit = useCallback(() => {
    setShowEndScreen(true);
    setShowTour(false);
  }, []);

  const handleTourComplete = useCallback(() => {
    setShowEndScreen(true);
    setShowTour(false);
  }, []);

  const handleTourSkip = useCallback(() => {
    setShowTour(false);
  }, []);

  const handleTourNext = useCallback(() => {
    setTourStep((s) => Math.min(s + 1, 9));
  }, []);

  const handleTourPrev = useCallback(() => {
    setTourStep((s) => Math.max(s - 1, 0));
  }, []);

  const handleNavigateFeature = useCallback((feature) => {
    setActiveView(feature);
  }, []);

  const handleFinalExit = useCallback(() => {
    if (onSessionEnd) {
      onSessionEnd();
    }
  }, [onSessionEnd]);

  // Show session end screen
  if (showEndScreen) {
    return (
      <SessionEndScreen
        sessionData={sessionData || { session_id: sessionId }}
        onExit={handleFinalExit}
      />
    );
  }

  const currentView = VIEW_CONTENT[activeView] || VIEW_CONTENT.dashboard;

  return (
    <div data-testid="sandbox-shell" className="min-h-screen bg-gray-50 flex flex-col">
      {/* Top Bar */}
      <header className="bg-[#111b2e] text-white px-4 py-3 flex items-center justify-between gap-4 sticky top-0 z-40">
        {/* Left: Logo + Badge */}
        <div className="flex items-center gap-3">
          <div className="h-8 w-8 rounded-lg bg-blue-600 flex items-center justify-center text-white font-bold text-sm">
            FC
          </div>
          <div className="hidden sm:block">
            <p className="text-sm font-semibold">ForgeCircle</p>
          </div>
          {/* Sandbox Mode Badge */}
          <span className="rounded-full bg-amber-500/20 border border-amber-500/30 px-3 py-0.5 text-xs font-semibold text-amber-300">
            Sandbox Mode
          </span>
        </div>

        {/* Right: Timer + Exit */}
        <div className="flex items-center gap-3">
          <SandboxTimer expiresAt={expiresAt} onExpire={handleExpire} />

          <button
            data-testid="sandbox-exit"
            onClick={handleExit}
            className="rounded-lg bg-red-600/80 hover:bg-red-600 px-3 py-1.5 text-sm font-medium text-white transition-colors"
          >
            Exit Sandbox
          </button>
        </div>
      </header>

      {/* Main Layout: Sidebar + Content */}
      <div className="flex flex-1 overflow-hidden">
        {/* Sidebar */}
        <aside
          data-testid="sandbox-sidebar"
          className="w-56 bg-white border-r border-gray-200 flex flex-col flex-shrink-0 overflow-y-auto"
        >
          <div className="p-3">
            <p className="text-xs font-semibold text-gray-400 uppercase tracking-wide mb-2 px-2">
              Navigate
            </p>
            <nav className="space-y-1">
              {SIDEBAR_ITEMS.map((item) => (
                <button
                  key={item.key}
                  onClick={() => setActiveView(item.key)}
                  className={`w-full flex items-center gap-3 rounded-lg px-3 py-2 text-sm font-medium transition-colors ${
                    activeView === item.key
                      ? 'bg-blue-50 text-blue-700'
                      : 'text-gray-700 hover:bg-gray-50'
                  }`}
                >
                  <span className="text-lg">{item.icon}</span>
                  <span>{item.label}</span>
                </button>
              ))}
            </nav>
          </div>
        </aside>

        {/* Main Content Area */}
        <main className="flex-1 overflow-y-auto p-6">
          <div className="max-w-4xl mx-auto">
            <h1 className="text-2xl font-bold text-gray-900 mb-1">{currentView.title}</h1>
            <p className="text-gray-600 mb-6">{currentView.description}</p>

            {/* Stats Cards */}
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 mb-8">
              {currentView.items.map((item) => (
                <div
                  key={item.label}
                  className="rounded-xl border border-gray-200 bg-white p-5 shadow-sm"
                >
                  <p className="text-3xl font-bold text-blue-600 mb-1">{item.value}</p>
                  <p className="text-sm text-gray-500">{item.label}</p>
                </div>
              ))}
            </div>

            {/* Sample Data Notice */}
            <div className="rounded-xl border border-blue-100 bg-blue-50 p-4">
              <div className="flex items-start gap-3">
                <span className="text-xl flex-shrink-0">ℹ️</span>
                <div className="text-sm text-blue-800">
                  <p className="font-semibold mb-1">Sample Data</p>
                  <p>
                    This is sample data for demonstration purposes. In your real
                    ForgeCircle instance, this will show your actual alumni, events,
                    jobs, and mentorship data.
                  </p>
                </div>
              </div>
            </div>
          </div>
        </main>
      </div>

      {/* Guided Tour Overlay */}
      {showTour && (
        <GuidedTour
          step={tourStep}
          totalSteps={10}
          onNext={handleTourNext}
          onPrev={handleTourPrev}
          onSkip={handleTourSkip}
          onComplete={handleTourComplete}
          onNavigateFeature={handleNavigateFeature}
        />
      )}
    </div>
  );
}
