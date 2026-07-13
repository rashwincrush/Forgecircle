/**
 * AuthLayout — Shared layout for all auth pages.
 * Based on the ForgeCircle Auth & Onboarding Prototype V2.
 *
 * Features:
 * - Dark brand rail on the left (logo, tagline, 5-step flow indicator)
 * - Teal (#0D9488) primary color design system
 * - Responsive: brand rail hides on mobile
 * - Flow indicator shows current step in the auth journey
 */

import React from 'react';

const FLOW_STEPS = [
  { num: 1, label: 'Sign Up' },
  { num: 2, label: 'Verify Email' },
  { num: 3, label: 'Login' },
  { num: 4, label: 'Approval Check' },
  { num: 5, label: 'Onboarding' },
];

export default function AuthLayout({ children, tagline, currentStep, showFlow = true, maxWidth = 640 }) {
  return (
    <div className="auth-v2-wrapper">
      {/* Brand Rail */}
      <aside className="auth-v2-rail">
        <div className="auth-v2-brand-mark">F</div>
        <div className="auth-v2-brand-name">ForgeCircle</div>
        {tagline && <div className="auth-v2-tagline">{tagline}</div>}

        {showFlow && (
          <div className="auth-v2-flow">
            {FLOW_STEPS.map((step) => {
              const isCompleted = currentStep && step.num < currentStep;
              const isActive = currentStep && step.num === currentStep;
              return (
                <div
                  key={step.num}
                  className={`auth-v2-flow-step ${isCompleted ? 'completed' : ''} ${isActive ? 'active' : ''}`}
                >
                  <div className="auth-v2-flow-num">
                    {isCompleted ? '\u2713' : step.num}
                  </div>
                  <span>{step.label}</span>
                </div>
              );
            })}
          </div>
        )}
      </aside>

      {/* Main Content */}
      <main className="auth-v2-main">
        <div className="auth-v2-card" style={{ maxWidth }}>
          {children}
        </div>
      </main>
    </div>
  );
}
