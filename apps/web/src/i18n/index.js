/**
 * @fileoverview i18n configuration for ForgeCircle web app.
 * Uses react-i18next for string translation.
 * Currently supports English (en) as the default/fallback language.
 * Additional languages can be added by creating new locale files and
 * adding them to the resources object below.
 */
import i18n from 'i18next';
import { initReactI18next } from 'react-i18next';
import en from './locales/en.json';

i18n.use(initReactI18next).init({
  resources: {
    en: {
      translation: en,
    },
  },
  lng: 'en',
  fallbackLng: 'en',
  interpolation: {
    escapeValue: false, // React already escapes by default
  },
});

export default i18n;
