/**
 * SessionEndScreen — V3-styled session end screen.
 * Uses sandbox-v3.css classes for consistency with the real product.
 */

import React, { useState } from 'react';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { useTranslation } from 'react-i18next';
import {
  ChartBarIcon,
  EnvelopeIcon,
  AdjustmentsHorizontalIcon,
  KeyIcon,
  BuildingOffice2Icon,
  CheckBadgeIcon,
} from '@heroicons/react/24/outline';
import './sandbox-v3.css';

const PRICING_PLANS = [
  {
    name: 'Starter',
    price: '₹4,999',
    period: '/month',
    seats: 'Up to 500 alumni',
    features: ['Alumni directory', 'Events management', 'Job board', '5 languages', 'CSV export', 'Email support'],
    highlight: false,
  },
  {
    name: 'Professional',
    price: '₹14,999',
    period: '/month',
    seats: 'Up to 5,000 alumni',
    features: ['Everything in Starter', 'Mentorship program', 'Advanced analytics', 'Bulk email campaigns', 'Custom branding', '22 Indian languages', 'API access', 'Priority support'],
    highlight: true,
    badge: 'Most popular',
  },
  {
    name: 'Enterprise',
    price: 'Custom',
    period: '',
    seats: 'Unlimited alumni',
    features: ['Everything in Professional', 'Multi-campus management', 'SSO (SAML/OAuth)', 'DPA + data residency', 'Dedicated success manager', 'Custom integrations', '99.9% uptime SLA'],
    highlight: false,
  },
];

const CROWN_JEWELS = [
  { Icon: ChartBarIcon, name: 'Advanced Analytics', description: 'Engagement metrics, alumni ROI tracking, placement outcomes' },
  { Icon: EnvelopeIcon, name: 'Bulk Email Campaigns', description: 'Send targeted emails to segments of your alumni base' },
  { Icon: AdjustmentsHorizontalIcon, name: 'Custom Branding', description: 'Your logo, colors, domain — white-label the platform' },
  { Icon: KeyIcon, name: 'API Keys & Webhooks', description: 'Integrate with your existing systems' },
  { Icon: BuildingOffice2Icon, name: 'Multi-campus', description: 'Manage multiple campuses from one dashboard' },
];

export default function SessionEndScreen({ sessionData, leadData, rolesTried, languagesTried, onExit }) {
  const { t } = useTranslation();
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
    } catch (err) {
      logger.error('Failed to request demo:', err);
      setDemoRequested(true);
    } finally {
      setRequesting(false);
    }
  };

  return (
    <div style={{ minHeight: '100vh', background: 'var(--fc-bg)', fontFamily: 'var(--fc-font-family)' }} role="document">
      {/* Header */}
      <header style={{ borderBottom: '1px solid var(--fc-border)', background: 'var(--fc-surface)' }} role="banner">
        <div style={{ maxWidth: '1152px', margin: '0 auto', padding: '16px 24px', display: 'flex', alignItems: 'center', gap: '8px' }}>
          <div className="sandbox-brand-mark" style={{ width: '32px', height: '32px', fontSize: '14px' }}>FC</div>
          <span style={{ fontWeight: 700, color: 'var(--fc-text-heading)' }}>ForgeCircle</span>
        </div>
      </header>

      {/* Main Content */}
      <main style={{ flex: 1, maxWidth: '1024px', margin: '0 auto', padding: '48px 24px' }} role="main">
        {/* Session Summary */}
        <div style={{ textAlign: 'center', marginBottom: '48px' }}>
          <span className="sandbox-pill" style={{ marginBottom: '16px', display: 'inline-flex', alignItems: 'center', gap: '6px' }}>
            <CheckBadgeIcon className="w-4 h-4" /> {t('sandbox.sessionEnd.sessionComplete')}
          </span>
          <h1 style={{ fontSize: '32px', fontWeight: 800, color: 'var(--fc-text-heading)', marginBottom: '12px', letterSpacing: '-0.5px' }}>
            {t('sandbox.sessionEnd.youExplored', { minutes: 15 })}
          </h1>
          <p style={{ fontSize: '18px', color: 'var(--fc-text-muted)', maxWidth: '640px', margin: '0 auto' }}>
            {t('sandbox.sessionEnd.dataDeleted')}
          </p>
        </div>

        {/* What You Explored */}
        <div className="sandbox-card" style={{ marginBottom: '32px' }}>
          <h2 style={{ fontSize: '20px', fontWeight: 700, color: 'var(--fc-text-heading)', marginBottom: '16px' }}>{t('sandbox.sessionEnd.whatYouExplored')}</h2>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(150px, 1fr))', gap: '16px' }}>
            <div style={{ textAlign: 'center' }}>
              <div className="sandbox-stat-value">{rolesTried.length}</div>
              <div className="sandbox-stat-label">{t('sandbox.sessionEnd.rolesTried')}</div>
            </div>
            <div style={{ textAlign: 'center' }}>
              <div className="sandbox-stat-value">{languagesTried.length}</div>
              <div className="sandbox-stat-label">{t('sandbox.sessionEnd.languagesTried')}</div>
            </div>
            <div style={{ textAlign: 'center' }}>
              <div className="sandbox-stat-value">15</div>
              <div className="sandbox-stat-label">{t('sandbox.sessionEnd.minutesExplored')}</div>
            </div>
            <div style={{ textAlign: 'center' }}>
              <div className="sandbox-stat-value">100%</div>
              <div className="sandbox-stat-label">{t('sandbox.sessionEnd.realProduct')}</div>
            </div>
          </div>
        </div>

        {/* Crown Jewels */}
        <div className="sandbox-card" style={{ marginBottom: '32px' }}>
          <h2 style={{ fontSize: '20px', fontWeight: 700, color: 'var(--fc-text-heading)', marginBottom: '8px' }}>{t('sandbox.sessionEnd.crownJewelsTitle')}</h2>
          <p style={{ fontSize: '14px', color: 'var(--fc-text-muted)', marginBottom: '16px' }}>
            {t('sandbox.sessionEnd.crownJewelsDesc')}
          </p>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(280px, 1fr))', gap: '16px' }}>
            {CROWN_JEWELS.map((jewel) => (
              <div key={jewel.name} className="sandbox-list-row">
                <jewel.Icon className="w-6 h-6" style={{ flexShrink: 0, color: 'var(--fc-primary)' }} />
                <div className="sandbox-list-info">
                  <div className="sandbox-list-title">{jewel.name}</div>
                  <div className="sandbox-list-meta">{jewel.description}</div>
                </div>
              </div>
            ))}
          </div>
        </div>

        {/* Pricing */}
        <div style={{ marginBottom: '32px' }}>
          <h2 style={{ fontSize: '24px', fontWeight: 800, color: 'var(--fc-text-heading)', textAlign: 'center', marginBottom: '8px' }}>Transparent Pricing</h2>
          <p style={{ fontSize: '14px', color: 'var(--fc-text-muted)', textAlign: 'center', marginBottom: '32px' }}>No hidden fees. No per-seat charges. Cancel anytime.</p>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(280px, 1fr))', gap: '24px' }}>
            {PRICING_PLANS.map((plan) => (
              <div
                key={plan.name}
                className="sandbox-card"
                style={{
                  border: plan.highlight ? '2px solid var(--fc-primary)' : '1px solid var(--fc-border)',
                  position: 'relative',
                }}
              >
                {plan.badge && (
                  <div style={{ position: 'absolute', top: '-12px', left: '50%', transform: 'translateX(-50%)' }}>
                    <span className="sandbox-pill" style={{ background: 'var(--fc-primary)', color: 'var(--fc-text-on-primary)' }}>
                      {plan.badge}
                    </span>
                  </div>
                )}
                <h3 style={{ fontSize: '18px', fontWeight: 700, color: 'var(--fc-text-heading)', marginBottom: '4px' }}>{plan.name}</h3>
                <p style={{ fontSize: '13px', color: 'var(--fc-text-muted)', marginBottom: '16px' }}>{plan.seats}</p>
                <div style={{ marginBottom: '16px' }}>
                  <span style={{ fontSize: '30px', fontWeight: 800, color: 'var(--fc-text-heading)' }}>{plan.price}</span>
                  <span style={{ fontSize: '14px', color: 'var(--fc-text-muted)' }}>{plan.period}</span>
                </div>
                <ul style={{ fontSize: '13px', color: 'var(--fc-text-body)', lineHeight: 1.8, paddingLeft: '20px', marginBottom: '24px' }}>
                  {plan.features.map((feature) => (
                    <li key={feature}>✓ {feature}</li>
                  ))}
                </ul>
                <button
                  className={`sandbox-btn ${plan.highlight ? 'sandbox-btn-primary' : 'sandbox-btn-secondary'}`}
                  style={{ width: '100%' }}
                >
                  {plan.name === 'Enterprise' ? 'Contact sales →' : 'Start free trial →'}
                </button>
              </div>
            ))}
          </div>
        </div>

        {/* Demo Request */}
        <div className="sandbox-card" style={{ textAlign: 'center' }}>
          {demoRequested ? (
            <>
              <h3 style={{ fontSize: '18px', fontWeight: 700, color: 'var(--fc-text-heading)', marginBottom: '8px', display: 'flex', alignItems: 'center', gap: '6px' }}>
                <CheckBadgeIcon className="w-5 h-5" style={{ color: 'var(--fc-success)' }} /> Demo requested!
              </h3>
              <p style={{ fontSize: '14px', color: 'var(--fc-text-muted)' }}>
                We'll reach out within 24 hours to schedule your personalized demo.
              </p>
            </>
          ) : (
            <>
              <h3 style={{ fontSize: '18px', fontWeight: 700, color: 'var(--fc-text-heading)', marginBottom: '8px' }}>Want to see more?</h3>
              <p style={{ fontSize: '14px', color: 'var(--fc-text-muted)', marginBottom: '16px' }}>
                Request a personalized demo with your institution's data.
              </p>
              <button onClick={handleRequestDemo} disabled={requesting} className="sandbox-btn sandbox-btn-primary">
                {requesting ? 'Requesting…' : 'Request a demo →'}
              </button>
            </>
          )}
        </div>

        {/* Exit */}
        <div style={{ textAlign: 'center', marginTop: '32px' }}>
          <p style={{ fontSize: '13px', color: 'var(--fc-text-muted)' }}>
            Questions? Email us at{' '}
            <a href="mailto:sales@forgecircle.com" style={{ color: 'var(--fc-primary)', fontWeight: 600 }}>
              sales@forgecircle.com
            </a>
          </p>
          <button onClick={onExit} className="sandbox-btn sandbox-btn-secondary" style={{ marginTop: '16px' }}>
            Exit sandbox →
          </button>
        </div>
      </main>
    </div>
  );
}
