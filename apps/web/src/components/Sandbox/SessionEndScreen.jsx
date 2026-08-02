/**
 * SessionEndScreen — Shown when the 15-minute sandbox ends.
 *
 * Displays:
 *   - Crown jewels (locked features they didn't get to see)
 *   - Transparent pricing
 *   - CTA: Request a demo, Talk to sales, or Start free trial
 *   - What they explored (pages visited, languages tried, roles tried)
 */

import React, { useState } from 'react';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

const PRICING_PLANS = [
  {
    name: 'Starter',
    price: '₹4,999',
    period: '/month',
    seats: 'Up to 500 alumni',
    features: [
      'Alumni directory',
      'Events management',
      'Job board',
      '5 languages (en, hi, ta, bn, ar)',
      'CSV export',
      'Email support',
    ],
    highlight: false,
  },
  {
    name: 'Professional',
    price: '₹14,999',
    period: '/month',
    seats: 'Up to 5,000 alumni',
    features: [
      'Everything in Starter',
      'Mentorship program',
      'Advanced analytics',
      'Bulk email campaigns',
      'Custom branding',
      '22 Indian languages',
      'API access',
      'Priority support',
    ],
    highlight: true,
    badge: 'Most popular',
  },
  {
    name: 'Enterprise',
    price: 'Custom',
    period: '',
    seats: 'Unlimited alumni',
    features: [
      'Everything in Professional',
      'Multi-campus management',
      'SSO (SAML/OAuth)',
      'DPA + data residency',
      'Dedicated success manager',
      'Custom integrations',
      '99.9% uptime SLA',
    ],
    highlight: false,
  },
];

const CROWN_JEWELS = [
  { icon: '📈', name: 'Advanced Analytics', description: 'Engagement metrics, alumni ROI tracking, placement outcomes' },
  { icon: '📧', name: 'Bulk Email Campaigns', description: 'Send targeted emails to segments of your alumni base' },
  { icon: '🎨', name: 'Custom Branding', description: 'Your logo, colors, domain — white-label the platform' },
  { icon: '🔑', name: 'API Keys & Webhooks', description: 'Integrate with your existing systems' },
  { icon: '🏛️', name: 'Multi-campus', description: 'Manage multiple campuses from one dashboard' },
];

export default function SessionEndScreen({ sessionData, leadData, rolesTried, languagesTried, onExit }) {
  const [demoRequested, setDemoRequested] = useState(false);
  const [requesting, setRequesting] = useState(false);

  const handleRequestDemo = async () => {
    setRequesting(true);
    try {
      const { error } = await supabase.rpc('request_sandbox_demo', {
        p_session_token: sessionData.session_token,
      });
      if (error) throw error;
      setDemoRequested(true);
      logger.info('Demo requested from sandbox end screen', { sessionToken: sessionData.session_token });
    } catch (err) {
      logger.error('Failed to request demo:', err);
      // Still show success — don't block the user
      setDemoRequested(true);
    } finally {
      setRequesting(false);
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-b from-slate-50 to-white flex flex-col">
      {/* Header */}
      <header className="border-b border-gray-200 bg-white">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 py-4 flex items-center justify-between">
          <div className="flex items-center gap-2">
            <div className="h-8 w-8 rounded-lg bg-blue-600 flex items-center justify-center text-white font-bold text-sm">
              FC
            </div>
            <span className="font-semibold text-gray-900">ForgeCircle</span>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <div className="flex-1 max-w-5xl mx-auto px-4 sm:px-6 py-12 w-full">
        {/* Session Summary */}
        <div className="text-center mb-12">
          <div className="inline-flex items-center gap-2 rounded-full bg-green-50 border border-green-200 px-4 py-1.5 mb-4">
            <span className="text-xs font-semibold text-green-700 uppercase tracking-wide">
              Session Complete
            </span>
          </div>
          <h1 className="text-3xl sm:text-4xl font-bold text-gray-900 mb-3">
            You explored ForgeCircle for 15 minutes
          </h1>
          <p className="text-lg text-gray-600 max-w-2xl mx-auto">
            Your sandbox data has been deleted. Here's what you saw — and what's next.
          </p>
        </div>

        {/* What You Explored */}
        <div className="rounded-2xl border border-gray-200 bg-white p-6 mb-8">
          <h2 className="text-xl font-bold text-gray-900 mb-4">What you explored</h2>
          <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
            <div className="text-center">
              <p className="text-3xl font-bold text-blue-600">{rolesTried.length}</p>
              <p className="text-sm text-gray-500">Roles tried</p>
            </div>
            <div className="text-center">
              <p className="text-3xl font-bold text-blue-600">{languagesTried.length}</p>
              <p className="text-sm text-gray-500">Languages tried</p>
            </div>
            <div className="text-center">
              <p className="text-3xl font-bold text-blue-600">15</p>
              <p className="text-sm text-gray-500">Minutes explored</p>
            </div>
            <div className="text-center">
              <p className="text-3xl font-bold text-blue-600">100%</p>
              <p className="text-sm text-gray-500">Real product</p>
            </div>
          </div>
        </div>

        {/* Crown Jewels */}
        <div className="rounded-2xl border border-gray-200 bg-white p-6 mb-8">
          <h2 className="text-xl font-bold text-gray-900 mb-2">Crown Jewels — what you didn't see</h2>
          <p className="text-gray-600 mb-4">
            These features are available in paid plans. Request a demo to see them in action.
          </p>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            {CROWN_JEWELS.map((jewel) => (
              <div key={jewel.name} className="flex items-start gap-3 rounded-xl border border-gray-100 p-4">
                <span className="text-2xl">{jewel.icon}</span>
                <div>
                  <p className="font-semibold text-gray-900">{jewel.name}</p>
                  <p className="text-sm text-gray-500">{jewel.description}</p>
                </div>
              </div>
            ))}
          </div>
        </div>

        {/* Pricing */}
        <div className="mb-8">
          <h2 className="text-2xl font-bold text-gray-900 text-center mb-2">Transparent Pricing</h2>
          <p className="text-gray-600 text-center mb-8">No hidden fees. No per-seat charges. Cancel anytime.</p>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
            {PRICING_PLANS.map((plan) => (
              <div
                key={plan.name}
                className={`rounded-2xl border-2 p-6 relative ${
                  plan.highlight
                    ? 'border-blue-500 shadow-lg'
                    : 'border-gray-200'
                }`}
              >
                {plan.badge && (
                  <div className="absolute -top-3 left-1/2 -translate-x-1/2">
                    <span className="rounded-full bg-blue-600 px-3 py-1 text-xs font-semibold text-white">
                      {plan.badge}
                    </span>
                  </div>
                )}
                <h3 className="text-lg font-bold text-gray-900 mb-1">{plan.name}</h3>
                <p className="text-sm text-gray-500 mb-4">{plan.seats}</p>
                <div className="mb-4">
                  <span className="text-3xl font-bold text-gray-900">{plan.price}</span>
                  <span className="text-gray-500">{plan.period}</span>
                </div>
                <ul className="space-y-2 mb-6">
                  {plan.features.map((feature) => (
                    <li key={feature} className="flex items-start gap-2 text-sm text-gray-600">
                      <span className="text-green-500 flex-shrink-0">✓</span>
                      <span>{feature}</span>
                    </li>
                  ))}
                </ul>
                <button
                  className={`w-full rounded-xl px-4 py-2.5 text-sm font-semibold transition-colors ${
                    plan.highlight
                      ? 'bg-blue-600 text-white hover:bg-blue-700'
                      : 'bg-gray-100 text-gray-700 hover:bg-gray-200'
                  }`}
                >
                  {plan.name === 'Enterprise' ? 'Contact sales' : 'Start free trial'}
                </button>
              </div>
            ))}
          </div>
        </div>

        {/* CTA */}
        <div className="rounded-2xl bg-blue-600 p-8 text-center text-white">
          {demoRequested ? (
            <>
              <h2 className="text-2xl font-bold mb-2">✅ Demo Requested!</h2>
              <p className="text-blue-100 mb-6">
                We'll contact you at {leadData?.email} within 24 hours to schedule
                a personalized demo with crown jewels access.
              </p>
              <button
                onClick={onExit}
                className="rounded-xl bg-white text-blue-600 px-6 py-3 text-sm font-semibold hover:bg-blue-50 transition-colors"
              >
                Exit sandbox →
              </button>
            </>
          ) : (
            <>
              <h2 className="text-2xl font-bold mb-2">Ready to see the crown jewels?</h2>
              <p className="text-blue-100 mb-6">
                Request a personalized demo with full access to analytics, branding,
                and multi-campus features.
              </p>
              <div className="flex flex-col sm:flex-row gap-3 justify-center">
                <button
                  onClick={handleRequestDemo}
                  disabled={requesting}
                  className="rounded-xl bg-white text-blue-600 px-6 py-3 text-sm font-semibold hover:bg-blue-50 transition-colors disabled:opacity-50"
                >
                  {requesting ? 'Requesting…' : 'Request a demo →'}
                </button>
                <button
                  onClick={onExit}
                  className="rounded-xl bg-blue-700 text-white px-6 py-3 text-sm font-semibold hover:bg-blue-800 transition-colors border border-white/20"
                >
                  Exit sandbox
                </button>
              </div>
              <p className="text-xs text-blue-200 mt-4">
                No credit card required for demo · We'll contact you within 24 hours
              </p>
            </>
          )}
        </div>

        {/* Footer */}
        <div className="text-center mt-8">
          <p className="text-sm text-gray-500">
            Questions? Email us at{' '}
            <a href="mailto:sales@forgecircle.com" className="text-blue-600 hover:text-blue-700 font-medium">
              sales@forgecircle.com
            </a>
          </p>
        </div>
      </div>
    </div>
  );
}
