/**
 * GuidedTour — V3-styled floating tour overlay.
 * Uses sandbox-tour classes from sandbox-v3.css.
 * Monochrome design matching the real V3 dashboard.
 */

import React from 'react';
import { useTranslation } from 'react-i18next';
import './sandbox-v3.css';

const TOUR_STEP_KEYS = [
  { titleKey: 'sandbox.tour.step0Title', bodyKey: 'sandbox.tour.step0Body', actionKey: 'sandbox.tour.step0Action', feature: 'dashboard' },
  { titleKey: 'sandbox.tour.step1Title', bodyKey: 'sandbox.tour.step1Body', actionKey: 'sandbox.tour.step1Action', feature: 'directory' },
  { titleKey: 'sandbox.tour.step2Title', bodyKey: 'sandbox.tour.step2Body', actionKey: 'sandbox.tour.step2Action', feature: 'directory' },
  { titleKey: 'sandbox.tour.step3Title', bodyKey: 'sandbox.tour.step3Body', actionKey: 'sandbox.tour.step3Action', feature: 'events' },
  { titleKey: 'sandbox.tour.step4Title', bodyKey: 'sandbox.tour.step4Body', actionKey: 'sandbox.tour.step4Action', feature: 'jobs' },
  { titleKey: 'sandbox.tour.step5Title', bodyKey: 'sandbox.tour.step5Body', actionKey: 'sandbox.tour.step5Action', feature: 'mentorship' },
  { titleKey: 'sandbox.tour.step6Title', bodyKey: 'sandbox.tour.step6Body', actionKey: 'sandbox.tour.step6Action', feature: 'dashboard' },
  { titleKey: 'sandbox.tour.step7Title', bodyKey: 'sandbox.tour.step7Body', actionKey: 'sandbox.tour.step7Action', feature: 'dashboard' },
  { titleKey: 'sandbox.tour.step8Title', bodyKey: 'sandbox.tour.step8Body', actionKey: 'sandbox.tour.step8Action', feature: 'export' },
  { titleKey: 'sandbox.tour.step9Title', bodyKey: 'sandbox.tour.step9Body', actionKey: 'sandbox.tour.step9Action', feature: 'dashboard' },
];

export default function GuidedTour({
  step,
  totalSteps,
  onNext,
  onBack,
  onSkip,
  onComplete,
  onNavigateFeature,
  onOpenSecurity,
  onSwitchLanguage,
  onSwitchRole,
}) {
  const { t } = useTranslation();
  const total = totalSteps || TOUR_STEP_KEYS.length;
  const current = TOUR_STEP_KEYS[step] || TOUR_STEP_KEYS[0];
  const isLastStep = step >= total - 1;
  const isFirstStep = step === 0;

  const handleNext = () => {
    if (current.feature && onNavigateFeature) {
      onNavigateFeature(current.feature);
    }
    if (step === 6 && onSwitchLanguage) onSwitchLanguage();
    if (step === 7 && onSwitchRole) onSwitchRole();
    if (step === 9 && onOpenSecurity) onOpenSecurity();

    if (isLastStep) {
      onComplete();
    } else {
      onNext();
    }
  };

  const handleBack = () => {
    if (onBack) {
      onBack();
    } else if (step > 0) {
      onNext(step - 1);
    }
  };

  return (
    <div className="sandbox-tour">
      {/* Header */}
      <div className="sandbox-tour-header">
        <span className="sandbox-tour-title">{t('sandbox.tour.step', { current: step + 1, total })}</span>
        <button onClick={onSkip} className="sandbox-tour-skip">{t('sandbox.tour.skip')}</button>
      </div>

      {/* Progress bar */}
      <div className="sandbox-tour-progress">
        <div
          className="sandbox-tour-progress-bar"
          style={{ width: `${((step + 1) / total) * 100}%` }}
        />
      </div>

      {/* Content */}
      <div className="sandbox-tour-body">
        <h3>{t(current.titleKey)}</h3>
        <p>{t(current.bodyKey)}</p>

        {/* Step indicators */}
        <div className="sandbox-tour-dots">
          {Array.from({ length: total }).map((_, i) => (
            <div
              key={i}
              className={`sandbox-tour-dot h-1.5 ${i === step ? 'active' : i < step ? 'done' : ''}`}
              style={i !== step ? { width: '6px' } : {}}
            />
          ))}
        </div>

        {/* Actions */}
        <div className="sandbox-tour-actions">
          {!isFirstStep ? (
            <button onClick={handleBack} className="sandbox-tour-back">
              {t('sandbox.tour.back')}
            </button>
          ) : (
            <span />
          )}
          <button onClick={handleNext} className="sandbox-btn sandbox-btn-primary">
            {isLastStep ? t('sandbox.tour.finish') : `${t(current.actionKey)} →`}
          </button>
        </div>
      </div>
    </div>
  );
}
