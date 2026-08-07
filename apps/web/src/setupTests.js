// jest-dom adds custom jest matchers for asserting on DOM nodes.
// allows you to do things like:
// expect(element).toHaveTextContent(/react/i)
// learn more: https://github.com/testing-library/jest-dom
import '@testing-library/jest-dom';
import { TextEncoder, TextDecoder } from 'util';

// Set test environment variables (replaces CRA's automatic .env loading)
process.env.REACT_APP_SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL || 'https://test.supabase.co';
process.env.REACT_APP_SUPABASE_ANON_KEY = process.env.REACT_APP_SUPABASE_ANON_KEY || 'test-anon-key';
process.env.REACT_APP_SUPABASE_KEY = process.env.REACT_APP_SUPABASE_KEY || 'test-anon-key';
process.env.NODE_ENV = 'test';

// Polyfill Web APIs that react-router v7 expects in the JSDOM test environment.
if (typeof global.TextEncoder === 'undefined') {
  global.TextEncoder = TextEncoder;
}
if (typeof global.TextDecoder === 'undefined') {
  global.TextDecoder = TextDecoder;
}

// Polyfill ResizeObserver for Radix UI Popover/Tooltip in JSDOM test environment
if (typeof global.ResizeObserver === 'undefined') {
  global.ResizeObserver = class ResizeObserver {
    observe() {}
    unobserve() {}
    disconnect() {}
  };
}

// Default mock for react-i18next — returns the key as the translation.
// Individual test files can override with jest.mock('react-i18next', ...)
// to provide English labels for specific key maps.
jest.mock('react-i18next', () => ({
  useTranslation: () => ({
    t: (key, options) => {
      if (options && typeof options.defaultValue === 'string') return options.defaultValue;
      return key;
    },
    i18n: { language: 'en', changeLanguage: jest.fn() },
  }),
  withTranslation: () => (Component) => Component,
  initReactI18next: { type: '3rdParty', init: jest.fn() },
}));
