/**
 * ExplorePage — Landing page for the "Explore ForgeCircle" sandbox.
 *
 * This is the entry point for prospective institutional clients to start
 * a 15-minute guided sandbox exploration of the real product.
 *
 * Flow: /explore (this page) → LeadForm → DualVerification → SandboxPage
 *
 * The page shows:
 *   - Hero with value proposition
 *   - Security & compliance badges
 *   - Discipline selection (Engineering, Management, Medical, Arts, Law)
 *   - What you get in 15 minutes
 *   - Trust signals (no credit card, data deleted, real product)
 */

import React, { useState, useEffect, lazy, Suspense } from 'react';
import { useNavigate } from 'react-router-dom';

// Lazy-load form and verification (Step 2 & 3) to keep initial bundle small
const LeadForm = lazy(() => import('../components/Sandbox/LeadForm'));
const DualVerification = lazy(() => import('../components/Sandbox/DualVerification'));

const DISCIPLINES = [
  {
    key: 'engineering',
    name: 'Engineering',
    icon: '⚙️',
    description: 'Technical universities, engineering colleges, IITs/NITs',
  },
  {
    key: 'management',
    name: 'Management',
    icon: '📊',
    description: 'Business schools, MBA programs, B-schools',
  },
  {
    key: 'medical',
    name: 'Medical',
    icon: '🏥',
    description: 'Medical colleges, dental schools, health sciences',
  },
  {
    key: 'arts',
    name: 'Arts & Science',
    icon: '🎨',
    description: 'Arts, humanities, science colleges, liberal arts',
  },
  {
    key: 'law',
    name: 'Law',
    icon: '⚖️',
    description: 'Law schools, legal education institutions',
  },
];

const TRUST_BADGES = [
  { icon: '🔒', label: 'DPDP Compliant' },
  { icon: '🌐', label: '22 Languages' },
  { icon: '⏱️', label: '15-min Session' },
  { icon: '🚫', label: 'No Credit Card' },
];

const WHAT_YOU_GET = [
  {
    icon: '🎓',
    title: 'Alumni Directory',
    description: 'Pre-loaded alumni profiles with real data',
  },
  {
    icon: '📅',
    title: 'Events & Reunions',
    description: 'Create and manage alumni events',
  },
  {
    icon: '💼',
    title: 'Job Board',
    description: 'Post jobs, track applications, match alumni',
  },
  {
    icon: '🤝',
    title: 'Mentorship',
    description: 'Connect alumni mentors with current students',
  },
  {
    icon: '🌐',
    title: 'Language Switcher',
    description: 'Try the platform in Hindi, Tamil, Bengali, Arabic',
  },
  {
    icon: '📥',
    title: 'Data Export',
    description: 'Actually export alumni data to CSV — proof, not claims',
  },
];

export default function ExplorePage() {
  const navigate = useNavigate();
  const [selectedDiscipline, setSelectedDiscipline] = useState(null);
  const [flowStep, setFlowStep] = useState('landing'); // landing → form → verification → sandbox
  const [leadData, setLeadData] = useState(null);
  const [sessionData, setSessionData] = useState(null);

  // Listen for lead-created event from LeadForm
  useEffect(() => {
    const handleLeadCreated = (e) => {
      setLeadData(e.detail);
      setFlowStep('verification');
      setTimeout(() => {
        document.getElementById('sandbox-form-section')?.scrollIntoView({
          behavior: 'smooth',
          block: 'start',
        });
      }, 100);
    };
    window.addEventListener('sandbox:lead-created', handleLeadCreated);
    return () => window.removeEventListener('sandbox:lead-created', handleLeadCreated);
  }, []);

  const handleDisciplineSelect = (disciplineKey) => {
    setSelectedDiscipline(disciplineKey);
    setFlowStep('form');
    setTimeout(() => {
      document.getElementById('sandbox-form-section')?.scrollIntoView({
        behavior: 'smooth',
        block: 'start',
      });
    }, 100);
  };

  const handleVerified = (session) => {
    // Navigate to /sandbox?session=TOKEN so the URL is shareable and refreshable.
    // The SandboxRoute loads the session via get_sandbox_session RPC.
    navigate(`/sandbox?session=${session.session_token}`);
  };

  const handleSessionEnd = () => {
    setSessionData(null);
    setLeadData(null);
    setSelectedDiscipline(null);
    setFlowStep('landing');
  };

  // Sandbox is now rendered via /sandbox route (navigated to in handleVerified).
  // This page only handles landing → form → verification steps.

  return (
    <div className="min-h-screen bg-gradient-to-b from-slate-50 to-white" role="document">
      {/* Header */}
      <header className="border-b border-gray-200 bg-white/80 backdrop-blur-sm sticky top-0 z-50" role="banner">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 py-4 flex items-center justify-between">
          <div className="flex items-center gap-2">
            <div className="h-8 w-8 rounded-lg bg-blue-600 flex items-center justify-center text-white font-bold text-sm">
              FC
            </div>
            <span className="font-semibold text-gray-900">ForgeCircle</span>
          </div>
          <a
            href="/login"
            className="text-sm font-medium text-gray-600 hover:text-gray-900 transition-colors"
          >
            Sign in →
          </a>
        </div>
      </header>

      {/* Hero Section */}
      <main role="main">
      <section aria-label="Sandbox introduction" className="max-w-4xl mx-auto px-4 sm:px-6 pt-16 pb-12 text-center">
        <div className="inline-flex items-center gap-2 rounded-full bg-slate-100 border border-slate-200 px-4 py-1.5 mb-6">
          <span className="text-xs font-semibold text-slate-700 uppercase tracking-wide">
            Explore ForgeCircle
          </span>
        </div>
        <h1 className="text-4xl sm:text-5xl font-bold text-gray-900 leading-tight mb-4">
          See ForgeCircle in 15 minutes.
          <br />
          <span className="text-blue-600">The real product. Not a demo video.</span>
        </h1>
        <p className="text-lg text-gray-600 max-w-2xl mx-auto mb-8">
          Explore a fully functional alumni engagement platform with seeded data.
          No credit card. No commitment. No sales call. Just explore.
        </p>

        {/* Trust Badges */}
        <div className="flex flex-wrap items-center justify-center gap-3 mb-12">
          {TRUST_BADGES.map((badge) => (
            <div
              key={badge.label}
              className="flex items-center gap-2 rounded-lg border border-gray-200 bg-white px-4 py-2 shadow-sm"
            >
              <span className="text-lg">{badge.icon}</span>
              <span className="text-sm font-medium text-gray-700">{badge.label}</span>
            </div>
          ))}
        </div>

        {/* Session Info Callout */}
        <div className="rounded-xl border border-slate-200 bg-slate-50 px-6 py-4 max-w-2xl mx-auto text-left">
          <div className="flex items-start gap-3">
            <span className="text-xl flex-shrink-0">⚠️</span>
            <div className="text-sm text-slate-800">
              <p className="font-semibold mb-1">One session per email and phone number</p>
              <p>
                Your sandbox data is automatically deleted after 15 minutes.
                Lead information is retained for follow-up. Educational email
                domain required (e.g., <code className="bg-slate-100 px-1 rounded">.ac.in</code>,{' '}
                <code className="bg-slate-100 px-1 rounded">.edu.sg</code>).
              </p>
            </div>
          </div>
        </div>
      </section>

      {/* Discipline Selection */}
      {flowStep === 'landing' && (
        <section aria-label="Choose your institution type" className="max-w-5xl mx-auto px-4 sm:px-6 pb-16">
          <h2 className="text-2xl font-bold text-gray-900 text-center mb-2">
            Choose your institution type
          </h2>
          <p className="text-gray-600 text-center mb-8">
            We'll seed your sandbox with discipline-relevant data
          </p>
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
            {DISCIPLINES.map((disc) => (
              <button
                key={disc.key}
                onClick={() => handleDisciplineSelect(disc.key)}
                className="group flex flex-col items-start gap-3 rounded-2xl border-2 border-gray-200 bg-white p-6 text-left transition-all hover:border-blue-500 hover:shadow-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-offset-2"
              >
                <span className="text-3xl">{disc.icon}</span>
                <div>
                  <h3 className="font-semibold text-gray-900 group-hover:text-blue-600 transition-colors">
                    {disc.name}
                  </h3>
                  <p className="text-sm text-gray-500 mt-1">{disc.description}</p>
                </div>
                <span className="mt-2 text-sm font-medium text-blue-600 opacity-0 group-hover:opacity-100 transition-opacity">
                  Start exploring →
                </span>
              </button>
            ))}
          </div>
        </section>
      )}

      {/* Lead Form Section (Step 2) */}
      {flowStep === 'form' && (
        <section aria-label="Your details" id="sandbox-form-section" className="max-w-2xl mx-auto px-4 sm:px-6 pb-16">
          <Suspense
            fallback={
              <div className="flex items-center justify-center py-20">
                <div className="spinner spinner-lg" aria-hidden="true" />
              </div>
            }
          >
            <LeadForm
              discipline={selectedDiscipline}
              onBack={() => {
                setFlowStep('landing');
                setSelectedDiscipline(null);
              }}
            />
          </Suspense>
        </section>
      )}

      {/* Dual Verification Section (Step 3) */}
      {flowStep === 'verification' && leadData && (
        <section aria-label="Email verification" id="sandbox-form-section" className="max-w-2xl mx-auto px-4 sm:px-6 pb-16">
          <Suspense
            fallback={
              <div className="flex items-center justify-center py-20">
                <div className="spinner spinner-lg" aria-hidden="true" />
              </div>
            }
          >
            <DualVerification
              leadData={leadData}
              onVerified={handleVerified}
              onBack={() => setFlowStep('form')}
            />
          </Suspense>
        </section>
      )}

      {/* What You Get Section */}
      {flowStep === 'landing' && (
        <section aria-label="What you'll explore" className="bg-gray-50 border-t border-gray-200 py-16">
          <div className="max-w-5xl mx-auto px-4 sm:px-6">
            <h2 className="text-2xl font-bold text-gray-900 text-center mb-2">
              What you'll explore in 15 minutes
            </h2>
            <p className="text-gray-600 text-center mb-10">
              A guided tour of the real product — not a curated demo
            </p>
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
              {WHAT_YOU_GET.map((item) => (
                <div
                  key={item.title}
                  className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm"
                >
                  <span className="text-2xl mb-3 block">{item.icon}</span>
                  <h3 className="font-semibold text-gray-900 mb-1">{item.title}</h3>
                  <p className="text-sm text-gray-600">{item.description}</p>
                </div>
              ))}
            </div>
          </div>
        </section>
      )}

      </main>

      {/* Footer */}
      <footer className="border-t border-gray-200 bg-white py-8">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 text-center">
          <p className="text-sm text-gray-500">
            ForgeCircle — Alumni Engagement Platform for Educational Institutions
          </p>
          <p className="text-xs text-gray-500 mt-2">
            DPDP Act 2023 (India) · PDPA (Singapore, Malaysia) · PDPL (UAE)
          </p>
        </div>
      </footer>
    </div>
  );
}
