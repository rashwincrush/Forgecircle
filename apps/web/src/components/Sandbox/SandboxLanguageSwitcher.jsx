/**
 * SandboxLanguageSwitcher — V3-styled language picker dropdown.
 * Uses sandbox-control + sandbox-dropdown classes from sandbox-v3.css.
 */

import React, { useState, useRef, useEffect } from 'react';
import { createPortal } from 'react-dom';
import { useTranslation } from 'react-i18next';
import { ChevronDownIcon, CheckIcon, LockClosedIcon, GlobeAltIcon } from '@heroicons/react/24/outline';
import { LOCALE_METADATA } from '../../hooks/useTenantLocales';
import './sandbox-v3.css';

// Sandbox unlocks: English + Hindi + Tamil + Malayalam
// All other languages are LOCKED (upsell to paid plans)
const UNLOCKED_LANGUAGES = ['en', 'hi', 'ta', 'ml'];
const LOCKED_INDIAN = ['bn', 'ar', 'te', 'mr', 'kn', 'gu', 'ur', 'pa', 'or'];
const LOCKED_INTERNATIONAL = ['fil', 'fa'];

export default function SandboxLanguageSwitcher({ activeLocale, onLocaleChange }) {
  const { t } = useTranslation();
  const [open, setOpen] = useState(false);
  const [showLockedInfo, setShowLockedInfo] = useState(null);
  const current = LOCALE_METADATA[activeLocale] || LOCALE_METADATA.en;
  const containerRef = useRef(null);

  const handleSelect = (locale) => {
    if (UNLOCKED_LANGUAGES.includes(locale)) {
      onLocaleChange(locale);
      setOpen(false);
    } else {
      setShowLockedInfo(locale);
    }
  };

  const renderLanguageButton = (locale, isLocked = false) => {
    const meta = LOCALE_METADATA[locale];
    if (!meta) return null;
    return (
      <button
        key={locale}
        onClick={() => handleSelect(locale)}
        disabled={isLocked}
        data-locale={locale}
        className={`sandbox-dropdown-item ${activeLocale === locale ? 'active' : ''}`}
        style={isLocked ? { opacity: 0.6 } : {}}
      >
        <span style={{ fontSize: '20px', flexShrink: 0 }}>{meta.flag || '🌐'}</span>
        <div>
          <div className="sandbox-dropdown-item-label">
            {meta.nativeName}
            {isLocked && <span style={{ fontSize: '11px', color: 'var(--fc-text-light)', marginLeft: '4px' }}>({meta.englishName})</span>}
          </div>
          {!isLocked && <div className="sandbox-dropdown-item-desc">{meta.englishName}</div>}
          {isLocked && <div className="sandbox-dropdown-item-desc">{t('sandbox.language.addOn')} · {meta.englishName}</div>}
        </div>
        {activeLocale === locale && !isLocked && (
          <CheckIcon className="w-4 h-4" style={{ marginLeft: 'auto', color: 'var(--fc-primary)' }} />
        )}
        {isLocked && <LockClosedIcon className="w-4 h-4" style={{ marginLeft: 'auto', color: 'var(--fc-text-light)' }} />}
      </button>
    );
  };

  // Get button position for fixed dropdown positioning
  const [buttonRect, setButtonRect] = useState(null);
  const buttonRef = useRef(null);

  useEffect(() => {
    if (open && buttonRef.current) {
      setButtonRect(buttonRef.current.getBoundingClientRect());
    }
  }, [open]);

  // Click-outside + Escape handler — replaces the full-screen backdrop overlay
  useEffect(() => {
    if (!open) return;
    const handleClickOutside = (e) => {
      if (containerRef.current && !containerRef.current.contains(e.target)) {
        const dropdown = document.querySelector('.sandbox-dropdown[data-portal="lang-switcher"]');
        if (dropdown && dropdown.contains(e.target)) return;
        setOpen(false);
      }
    };
    const handleEscape = (e) => {
      if (e.key === 'Escape') setOpen(false);
    };
    document.addEventListener('mousedown', handleClickOutside);
    document.addEventListener('keydown', handleEscape);
    return () => {
      document.removeEventListener('mousedown', handleClickOutside);
      document.removeEventListener('keydown', handleEscape);
    };
  }, [open]);

  return (
    <div ref={containerRef} style={{ position: 'relative' }}>
      <button
        ref={buttonRef}
        onClick={() => setOpen(!open)}
        className="sandbox-control"
        data-testid="sandbox-language-switcher"
        title={t('sandbox.language.switcherTitle')}
      >
        <span style={{ fontSize: '16px' }}>{current.flag || '🌐'}</span>
        <span>{current.nativeName}</span>
        <ChevronDownIcon className="w-3 h-3" style={{ opacity: 0.5 }} />
      </button>

      {open && createPortal(
        <div
          className="sandbox-dropdown"
          data-portal="lang-switcher"
          style={{
            maxWidth: '320px',
            zIndex: 9999,
            position: 'fixed',
            top: buttonRect ? buttonRect.bottom + 8 : 'auto',
            right: buttonRect ? window.innerWidth - buttonRect.right : 'auto',
          }}
        >
          <div className="sandbox-dropdown-header" style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
            <GlobeAltIcon className="w-4 h-4" /> {t('sandbox.language.switcherTitle')}
          </div>
          <div className="sandbox-dropdown-header" style={{ color: 'var(--fc-success-text)', borderBottom: 'none' }}>{t('sandbox.language.tryNow')}</div>
          {UNLOCKED_LANGUAGES.map((locale) => renderLanguageButton(locale, false))}
          <div className="sandbox-dropdown-header" style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
            <LockClosedIcon className="w-4 h-4" /> {t('sandbox.language.indianAddOn')}
          </div>
          {LOCKED_INDIAN.map((locale) => renderLanguageButton(locale, true))}
          <div className="sandbox-dropdown-header" style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
            <LockClosedIcon className="w-4 h-4" /> {t('sandbox.language.internationalEnterprise')}
          </div>
          {LOCKED_INTERNATIONAL.map((locale) => renderLanguageButton(locale, true))}
        </div>,
        document.body
      )}

      {showLockedInfo && createPortal(
        <div style={{ position: 'fixed', inset: 0, zIndex: 9999, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: '16px' }}>
          <div style={{ position: 'absolute', inset: 0, background: 'rgba(15,23,42,0.2)' }} onClick={() => setShowLockedInfo(null)} />
          <div className="sandbox-card" style={{ position: 'relative', maxWidth: '400px', margin: '0 auto' }}>
            <div style={{ textAlign: 'center', marginBottom: '16px' }}>
              <span style={{ fontSize: '32px' }}>{LOCALE_METADATA[showLockedInfo]?.flag || '🌐'}</span>

              <h3 style={{ fontSize: '18px', fontWeight: 700, color: 'var(--fc-text-heading)', marginTop: '8px' }}>
                {LOCALE_METADATA[showLockedInfo]?.nativeName}
              </h3>
              <p style={{ fontSize: '13px', color: 'var(--fc-text-muted)' }}>
                {LOCALE_METADATA[showLockedInfo]?.englishName}
              </p>
            </div>
            <div className="sandbox-callout">
              <div>
                <div className="sandbox-callout-text">
                  {t('sandbox.language.availableInPlans')}
                </div>
              </div>
            </div>
            <div style={{ display: 'flex', gap: '8px', marginTop: '16px' }}>
              <button onClick={() => setShowLockedInfo(null)} className="sandbox-btn sandbox-btn-secondary" style={{ flex: 1 }}>
                {t('sandbox.language.maybeLater')}
              </button>
              <button onClick={() => setShowLockedInfo(null)} className="sandbox-btn sandbox-btn-primary" style={{ flex: 1 }}>
                {t('sandbox.language.seePricing')}
              </button>
            </div>
          </div>
        </div>,
        document.body
      )}
    </div>
  );
}
