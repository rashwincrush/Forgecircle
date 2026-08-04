/**
 * SandboxLanguageSwitcher — Phase 5 language switcher for the sandbox.
 *
 * Upgrades the inline <select> in SandboxPage to a visual language picker
 * that shows:
 *   - 5 unlocked languages (en, hi, ta, bn, ar) — try them instantly
 *   - 7 locked Indian languages (te, mr, kn, gu, ml, ur, pa) — add-on upsell
 *   - 3 locked international languages (or, fil, fa) — enterprise upsell
 *
 * Uses existing i18n infrastructure (react-i18next + LOCALE_METADATA).
 * Switching language triggers:
 *   1. i18n.changeLanguage(locale)
 *   2. SandboxPage refetches seed data for the new locale
 *   3. Activity tracking (languages_tried)
 *
 * NEP 2020 alignment: 22 Indian languages supported.
 */

import React, { useState } from 'react';
import { LOCALE_METADATA } from '../../hooks/useTenantLocales';

// Languages unlocked in sandbox (have locale files)
const UNLOCKED_LANGUAGES = ['en', 'hi', 'ta', 'bn', 'ar'];

// Indian languages locked (add-on in paid plans)
const LOCKED_INDIAN = ['te', 'mr', 'kn', 'gu', 'ml', 'ur', 'pa', 'or'];

// International languages locked (enterprise)
const LOCKED_INTERNATIONAL = ['fil', 'fa'];

export default function SandboxLanguageSwitcher({ activeLocale, onLocaleChange }) {
  const [open, setOpen] = useState(false);
  const [showLockedInfo, setShowLockedInfo] = useState(null);

  const current = LOCALE_METADATA[activeLocale] || LOCALE_METADATA.en;

  const handleSelect = (locale) => {
    if (UNLOCKED_LANGUAGES.includes(locale)) {
      onLocaleChange(locale);
      setOpen(false);
    } else {
      // Show locked info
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
        className={`w-full flex items-center gap-3 rounded-lg p-3 text-left transition-colors ${
          activeLocale === locale
            ? 'bg-blue-50 ring-1 ring-blue-300'
            : isLocked
              ? 'opacity-60 hover:opacity-80 cursor-pointer'
              : 'hover:bg-gray-50'
        }`}
      >
        <span className="text-2xl flex-shrink-0">{meta.flag || '🌐'}</span>
        <div className="min-w-0 flex-1">
          <p className="text-sm font-medium text-gray-900">
            {meta.nativeName}
            {isLocked && <span className="text-xs text-gray-400 ml-1">({meta.englishName})</span>}
          </p>
          {!isLocked && (
            <p className="text-xs text-gray-500">{meta.englishName}</p>
          )}
          {isLocked && (
            <p className="text-xs text-slate-600">Add-on · {meta.englishName}</p>
          )}
        </div>
        {activeLocale === locale && !isLocked && (
          <span className="text-blue-600 flex-shrink-0">✓</span>
        )}
        {isLocked && (
          <span className="text-slate-500 flex-shrink-0">🔒</span>
        )}
      </button>
    );
  };

  return (
    <div className="relative">
      {/* Trigger */}
      <button
        onClick={() => setOpen(!open)}
        className="flex items-center gap-2 rounded-lg bg-white/10 border border-white/20 px-3 py-1.5 text-sm text-white hover:bg-white/20 transition-colors"
        title="Switch language — 22 Indian languages supported (NEP 2020)"
      >
        <span className="text-lg">{current.flag || '🌐'}</span>
        <span className="hidden sm:inline">{current.nativeName}</span>
        <svg className="h-4 w-4 opacity-60" fill="none" viewBox="0 0 24 24" stroke="currentColor">
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M19 9l-7 7-7-7" />
        </svg>
      </button>

      {/* Dropdown */}
      {open && (
        <>
          <div className="fixed inset-0 z-40" onClick={() => setOpen(false)} />
          <div className="absolute right-0 mt-2 w-72 rounded-xl bg-white shadow-2xl border border-gray-200 z-50 overflow-hidden max-h-[80vh] overflow-y-auto">
            {/* Header */}
            <div className="px-4 py-3 border-b border-gray-100 bg-gradient-to-r from-blue-50 to-purple-50">
              <p className="text-xs font-semibold text-blue-700 uppercase tracking-wide">
                🌐 Language Switcher
              </p>
              <p className="text-xs text-gray-600 mt-1">
                22 Indian languages · NEP 2020 aligned
              </p>
            </div>

            {/* Unlocked */}
            <div className="p-2">
              <p className="text-xs font-semibold text-green-600 uppercase tracking-wide px-3 py-1">
                ✅ Try them now
              </p>
              {UNLOCKED_LANGUAGES.map((locale) => renderLanguageButton(locale, false))}
            </div>

            {/* Locked Indian */}
            <div className="p-2 border-t border-gray-100">
              <p className="text-xs font-semibold text-slate-600 uppercase tracking-wide px-3 py-1">
                🔒 Indian languages (add-on)
              </p>
              {LOCKED_INDIAN.map((locale) => renderLanguageButton(locale, true))}
            </div>

            {/* Locked International */}
            <div className="p-2 border-t border-gray-100">
              <p className="text-xs font-semibold text-gray-400 uppercase tracking-wide px-3 py-1">
                🔒 International (enterprise)
              </p>
              {LOCKED_INTERNATIONAL.map((locale) => renderLanguageButton(locale, true))}
            </div>

            {/* Footer */}
            <div className="px-4 py-3 border-t border-gray-100 bg-gray-50">
              <p className="text-xs text-gray-500">
                💡 Switching language updates the entire interface —
                not just labels, but data display formats too.
              </p>
            </div>
          </div>
        </>
      )}

      {/* Locked Language Info Modal */}
      {showLockedInfo && (
        <div className="fixed inset-0 z-[60] flex items-center justify-center p-4">
          <div
            className="absolute inset-0 bg-black/50"
            onClick={() => setShowLockedInfo(null)}
          />
          <div className="relative w-full max-w-sm rounded-2xl bg-white shadow-2xl p-6">
            <div className="text-center mb-4">
              <span className="text-4xl">{LOCALE_METADATA[showLockedInfo]?.flag || '🌐'}</span>
              <h3 className="text-lg font-bold text-gray-900 mt-2">
                {LOCALE_METADATA[showLockedInfo]?.nativeName}
              </h3>
              <p className="text-sm text-gray-500">
                {LOCALE_METADATA[showLockedInfo]?.englishName}
              </p>
            </div>

            <div className="rounded-xl bg-slate-50 border border-slate-200 p-4 mb-4">
              <p className="text-sm text-slate-800">
                This language is available as an add-on in the{' '}
                <strong>Professional</strong> and <strong>Enterprise</strong> plans.
              </p>
            </div>

            <div className="space-y-2 mb-4">
              <p className="text-sm font-semibold text-gray-900">What you get:</p>
              <ul className="text-sm text-gray-600 space-y-1">
                <li>• Full interface translation</li>
                <li>• Date/number formatting in locale</li>
                <li>• RTL support (for Urdu, Arabic, Persian)</li>
                <li>• Per-user language preference</li>
              </ul>
            </div>

            <div className="flex gap-2">
              <button
                onClick={() => setShowLockedInfo(null)}
                className="flex-1 rounded-xl border border-gray-300 px-4 py-2.5 text-sm font-medium text-gray-700 hover:bg-gray-50"
              >
                Maybe later
              </button>
              <button
                onClick={() => setShowLockedInfo(null)}
                className="flex-1 rounded-xl bg-blue-600 px-4 py-2.5 text-sm font-semibold text-white hover:bg-blue-700"
              >
                See pricing →
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
