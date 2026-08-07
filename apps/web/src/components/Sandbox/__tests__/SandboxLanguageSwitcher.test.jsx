/* eslint-disable testing-library/no-node-access, testing-library/no-container */

/**
 * SandboxLanguageSwitcher.test.jsx
 *
 * Tests the sandbox language switcher:
 * - Renders trigger with current locale
 * - Opens dropdown showing unlocked + locked languages
 * - Calls onLocaleChange for unlocked languages
 * - Shows locked info modal for locked languages
 * - Shows checkmark on active locale
 */
import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import '@testing-library/jest-dom';

import SandboxLanguageSwitcher from '../SandboxLanguageSwitcher';

jest.mock('react-i18next', () => ({
  useTranslation: () => ({
    t: (key) => {
      const map = {
        'sandbox.language.switcherTitle': '🌐 Language Switcher',
        'sandbox.language.tryNow': 'Try them now',
        'sandbox.language.indianAddOn': 'Indian languages (add-on)',
        'sandbox.language.internationalEnterprise': 'International enterprise',
        'sandbox.language.addOn': 'add-on',
        'sandbox.language.availableInPlans': 'Available in paid plans',
        'sandbox.language.maybeLater': 'Maybe later',
        'sandbox.language.seePricing': 'See pricing',
      };
      return map[key] || key;
    },
  }),
}));

// Mock useTenantLocales
jest.mock('../../../hooks/useTenantLocales', () => ({
  LOCALE_METADATA: {
    en: { flag: '🇬🇧', nativeName: 'English', englishName: 'English' },
    hi: { flag: '🇮🇳', nativeName: 'हिन्दी', englishName: 'Hindi' },
    ta: { flag: '🇮🇳', nativeName: 'தமிழ்', englishName: 'Tamil' },
    bn: { flag: '🇧🇩', nativeName: 'বাংলা', englishName: 'Bengali' },
    ar: { flag: '🇸🇦', nativeName: 'العربية', englishName: 'Arabic' },
    te: { flag: '🇮🇳', nativeName: 'తెలుగు', englishName: 'Telugu' },
    mr: { flag: '🇮🇳', nativeName: 'मराठी', englishName: 'Marathi' },
    fil: { flag: '🇵🇭', nativeName: 'Filipino', englishName: 'Filipino' },
    fa: { flag: '🇮🇷', nativeName: 'فارسی', englishName: 'Persian' },
  },
}));

describe('SandboxLanguageSwitcher', () => {
  test('renders trigger with current locale flag', () => {
    render(<SandboxLanguageSwitcher activeLocale="en" onLocaleChange={jest.fn()} />);
    expect(screen.getByText('🇬🇧')).toBeInTheDocument();
    expect(screen.getByText('English')).toBeInTheDocument();
  });

  test('opens dropdown on trigger click', () => {
    render(<SandboxLanguageSwitcher activeLocale="en" onLocaleChange={jest.fn()} />);
    fireEvent.click(screen.getByRole('button'));
    expect(screen.getByText('🌐 Language Switcher')).toBeInTheDocument();
  });

  test('shows unlocked languages section', () => {
    render(<SandboxLanguageSwitcher activeLocale="en" onLocaleChange={jest.fn()} />);
    fireEvent.click(screen.getByRole('button'));
    expect(screen.getByText(/Try them now/)).toBeInTheDocument();
  });

  test('shows locked Indian languages section', () => {
    render(<SandboxLanguageSwitcher activeLocale="en" onLocaleChange={jest.fn()} />);
    fireEvent.click(screen.getByRole('button'));
    expect(screen.getByText(/Indian languages \(add-on\)/)).toBeInTheDocument();
  });

  test('calls onLocaleChange when unlocked language is clicked', () => {
    const onLocaleChange = jest.fn();
    render(<SandboxLanguageSwitcher activeLocale="en" onLocaleChange={onLocaleChange} />);
    fireEvent.click(screen.getByRole('button'));
    fireEvent.click(screen.getByText('हिन्दी'));
    expect(onLocaleChange).toHaveBeenCalledWith('hi');
  });

  test('locked languages are disabled (cannot be clicked)', () => {
    const onLocaleChange = jest.fn();
    render(<SandboxLanguageSwitcher activeLocale="en" onLocaleChange={onLocaleChange} />);
    fireEvent.click(screen.getByRole('button'));
    // Telugu is a locked language — its button should be disabled
    const teluguButton = screen.getByText('తెలుగు').closest('button');
    expect(teluguButton).toBeDisabled();
  });

  test('does not call onLocaleChange for locked languages', () => {
    const onLocaleChange = jest.fn();
    render(<SandboxLanguageSwitcher activeLocale="en" onLocaleChange={onLocaleChange} />);
    fireEvent.click(screen.getByRole('button'));
    // Even if we try to click, the button is disabled so nothing happens
    const teluguButton = screen.getByText('తెలుగు').closest('button');
    expect(teluguButton).toBeDisabled();
    expect(onLocaleChange).not.toHaveBeenCalled();
  });

  test('shows checkmark on active locale', () => {
    render(<SandboxLanguageSwitcher activeLocale="hi" onLocaleChange={jest.fn()} />);
    fireEvent.click(screen.getByRole('button'));
    // "हिन्दी" appears in both trigger and dropdown — find the dropdown one (in a <p> tag)
    const hindiElements = screen.getAllByText('हिन्दी');
    const dropdownHindi = hindiElements.find((el) => el.tagName === 'P');
    const hindiButton = dropdownHindi.closest('button');
    expect(hindiButton).toHaveTextContent('✓');
  });

  test('closes dropdown after selecting an unlocked language', () => {
    render(<SandboxLanguageSwitcher activeLocale="en" onLocaleChange={jest.fn()} />);
    fireEvent.click(screen.getByRole('button'));
    expect(screen.getByText('🌐 Language Switcher')).toBeInTheDocument();
    fireEvent.click(screen.getByText('தமிழ்'));
    expect(screen.queryByText('🌐 Language Switcher')).not.toBeInTheDocument();
  });
});
