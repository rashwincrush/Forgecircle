/**
 * @fileoverview i18n configuration for ForgeCircle web app.
 * Uses react-i18next for string translation.
 *
 * Language add-on model:
 *   - English (en) is always available (default + fallback)
 *   - Tenant admin purchases a language add-on → sets it as second_locale
 *   - Users toggle between English and the tenant's second language
 *   - Available locales are enforced by useTenantLocales hook (DB-driven)
 *
 * To add a new language:
 *   1. Create a new locale file in ./locales/<code>.json
 *   2. Add it to the resources object below
 *   3. Register it in feature_catalog (DB) as a lang_<code> feature
 *   4. Create a package for it in the packages table
 */
import i18n from 'i18next';
import { initReactI18next } from 'react-i18next';
import en from './locales/en.json';
import hi from './locales/hi.json';
import ar from './locales/ar.json';
import ta from './locales/ta.json';
import bn from './locales/bn.json';
import ml from './locales/ml.json';
import te from './locales/te.json';
import kn from './locales/kn.json';

i18n.use(initReactI18next).init({
  resources: {
    en: { translation: en },
    hi: { translation: hi },
    ar: { translation: ar },
    ta: { translation: ta },
    bn: { translation: bn },
    ml: { translation: ml },
    te: { translation: te },
    kn: { translation: kn },
  },
  lng: 'en',
  fallbackLng: 'en',
  supportedLngs: ['en', 'hi', 'ar', 'ta', 'bn', 'ml', 'te', 'kn'],
  interpolation: {
    escapeValue: false, // React already escapes by default
  },
});

export default i18n;
