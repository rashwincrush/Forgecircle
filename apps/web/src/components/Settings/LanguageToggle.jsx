/**
 * LanguageToggle — User-facing language switcher.
 *
 * Shows a simple toggle between English and the tenant's second language.
 * If the tenant has no second language configured, only English is shown.
 *
 * Usage: <LanguageToggle />
 */

import React from 'react';
import { useTenantLocales, LOCALE_METADATA } from '../../hooks/useTenantLocales';
import toast from 'react-hot-toast';
import { GlobeAltIcon } from '@heroicons/react/24/outline';
import logger from '../../utils/logger';

export default function LanguageToggle() {
  const { availableLocales, effectiveLocale, setUserLocale } = useTenantLocales();

  const handleSwitch = async (locale) => {
    if (locale === effectiveLocale) return;
    try {
      await setUserLocale(locale);
      toast.success(
        locale === 'en'
          ? 'Switched to English'
          : `Switched to ${LOCALE_METADATA[locale]?.nativeName || locale}`
      );
    } catch (err) {
      logger.error('Failed to switch language:', err);
      toast.error(err.message || 'Failed to switch language');
    }
  };

  // If only English is available, show a disabled state
  if (availableLocales.length <= 1) {
    return (
      <div className="flex items-center gap-3 rounded-lg border border-gray-200 p-4 bg-gray-50">
        <GlobeAltIcon className="h-5 w-5 text-gray-400" />
        <div>
          <p className="text-sm font-medium text-gray-700">Language</p>
          <p className="text-xs text-gray-500">
            English only. Contact your institution admin to enable additional languages.
          </p>
        </div>
      </div>
    );
  }

  const otherLocales = availableLocales.filter((l) => l !== 'en');
  const otherNames = otherLocales.map((l) => LOCALE_METADATA[l]?.nativeName || l);

  return (
    <div className="space-y-3">
      <div className="flex items-center gap-2">
        <GlobeAltIcon className="h-5 w-5 text-gray-600" />
        <h3 className="text-sm font-semibold text-gray-800">Language</h3>
      </div>
      <p className="text-xs text-gray-500">
        {otherLocales.length === 1
          ? `Switch between English and ${otherNames[0]}.`
          : otherLocales.length > 1
            ? `Choose from ${availableLocales.length} languages: English, ${otherNames.join(', ')}.`
            : 'English only.'}
      </p>
      <div className="flex flex-wrap gap-2">
        {availableLocales.map((locale) => {
          const meta = LOCALE_METADATA[locale] || { nativeName: locale, flag: '🌐' };
          const isActive = locale === effectiveLocale;
          return (
            <button
              key={locale}
              onClick={() => handleSwitch(locale)}
              className={`flex items-center gap-2 rounded-lg border px-4 py-2 text-sm font-medium transition-colors ${
                isActive
                  ? 'border-blue-500 bg-blue-50 text-blue-700'
                  : 'border-gray-300 bg-white text-gray-700 hover:bg-gray-50'
              }`}
            >
              <span className="text-base">{meta.flag}</span>
              <span>{meta.nativeName}</span>
              {isActive && (
                <svg className="h-4 w-4" fill="currentColor" viewBox="0 0 20 20">
                  <path
                    fillRule="evenodd"
                    d="M16.704 4.153a.75.75 0 01.143 1.052l-8 10.5a.75.75 0 01-1.127.075l-4.5-4.5a.75.75 0 011.06-1.06l3.854 3.853 7.146-9.397a.75.75 0 011.052-.143z"
                    clipRule="evenodd"
                  />
                </svg>
              )}
            </button>
          );
        })}
      </div>
    </div>
  );
}
