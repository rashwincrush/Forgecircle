/* eslint-disable testing-library/no-node-access, testing-library/no-container */

/**
 * GuidedTour.test.jsx
 *
 * Tests the 10-step guided tour:
 * - Renders current step title and body
 * - Shows "Step X of Y" in header
 * - Shows progress bar
 * - Calls onNext when "Next" is clicked
 * - Calls onComplete on last step
 * - Calls onSkip when "Skip tour" is clicked
 * - Calls onNavigateFeature with the step's feature
 * - Calls onSwitchLanguage on step 6
 * - Calls onSwitchRole on step 7
 * - Calls onOpenSecurity on step 9
 */
import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import '@testing-library/jest-dom';

import GuidedTour from '../GuidedTour';

jest.mock('react-i18next', () => ({
  useTranslation: () => ({
    t: (key, options) => {
      const map = {
        'sandbox.tour.step': 'Tour Step {{current}} of {{total}}',
        'sandbox.tour.skip': 'Skip tour ✕',
        'sandbox.tour.back': '← Back',
        'sandbox.tour.finish': 'Finish & explore →',
        'sandbox.tour.step0Title': 'Welcome to your sandbox!',
        'sandbox.tour.step0Body': "Let's take a quick tour of what ForgeCircle can do.",
        'sandbox.tour.step0Action': 'Start the tour',
        'sandbox.tour.step1Title': 'Alumni Directory',
        'sandbox.tour.step1Body': 'Browse and search your alumni network.',
        'sandbox.tour.step1Action': 'View directory',
        'sandbox.tour.step2Title': 'Events',
        'sandbox.tour.step2Body': 'Create and manage alumni events.',
        'sandbox.tour.step2Action': 'Continue',
        'sandbox.tour.step3Title': 'Events',
        'sandbox.tour.step3Body': 'Manage your events.',
        'sandbox.tour.step3Action': 'Continue',
        'sandbox.tour.step4Title': 'Jobs',
        'sandbox.tour.step4Body': 'Post and browse job opportunities.',
        'sandbox.tour.step4Action': 'Continue',
        'sandbox.tour.step5Title': 'Mentorship',
        'sandbox.tour.step5Body': 'Connect alumni with students for mentorship.',
        'sandbox.tour.step5Action': 'Continue',
        'sandbox.tour.step6Title': 'Languages',
        'sandbox.tour.step6Body': 'Try different languages.',
        'sandbox.tour.step6Action': 'Try a language',
        'sandbox.tour.step7Title': 'Roles',
        'sandbox.tour.step7Body': 'Switch between roles.',
        'sandbox.tour.step7Action': 'Try a role',
        'sandbox.tour.step8Title': 'Export',
        'sandbox.tour.step8Body': 'Export your data.',
        'sandbox.tour.step8Action': 'Continue',
        'sandbox.tour.step9Title': 'Security',
        'sandbox.tour.step9Body': 'Review security features.',
        'sandbox.tour.step9Action': 'Finish & explore',
      };
      let result = map[key] || key;
      if (options) {
        Object.keys(options).forEach((opt) => {
          if (opt !== 'defaultValue') {
            result = result.replace(new RegExp(`{{${opt}}}`, 'g'), options[opt]);
          }
        });
      }
      return result;
    },
  }),
}));

const defaultProps = {
  step: 0,
  totalSteps: 10,
  onNext: jest.fn(),
  onSkip: jest.fn(),
  onComplete: jest.fn(),
  onNavigateFeature: jest.fn(),
  onOpenSecurity: jest.fn(),
  onSwitchLanguage: jest.fn(),
  onSwitchRole: jest.fn(),
};

describe('GuidedTour', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('renders step 1 title "Welcome to your sandbox!"', () => {
    render(<GuidedTour {...defaultProps} step={0} />);
    expect(screen.getByText('Welcome to your sandbox!')).toBeInTheDocument();
  });

  test('shows "Tour Step 1 of 10" in header', () => {
    render(<GuidedTour {...defaultProps} step={0} />);
    expect(screen.getByText('Tour Step 1 of 10')).toBeInTheDocument();
  });

  test('shows "Skip tour" button', () => {
    render(<GuidedTour {...defaultProps} step={0} />);
    expect(screen.getByText('Skip tour ✕')).toBeInTheDocument();
  });

  test('calls onSkip when Skip button is clicked', () => {
    render(<GuidedTour {...defaultProps} step={0} />);
    fireEvent.click(screen.getByText('Skip tour ✕'));
    expect(defaultProps.onSkip).toHaveBeenCalledTimes(1);
  });

  test('shows "Start the tour →" button on first step', () => {
    render(<GuidedTour {...defaultProps} step={0} />);
    expect(screen.getByText('Start the tour →')).toBeInTheDocument();
  });

  test('does not show Back button on first step', () => {
    render(<GuidedTour {...defaultProps} step={0} />);
    expect(screen.queryByText('← Back')).not.toBeInTheDocument();
  });

  test('shows Back button on non-first step', () => {
    render(<GuidedTour {...defaultProps} step={3} />);
    expect(screen.getByText('← Back')).toBeInTheDocument();
  });

  test('calls onNext when Next button is clicked', () => {
    render(<GuidedTour {...defaultProps} step={0} />);
    fireEvent.click(screen.getByText('Start the tour →'));
    expect(defaultProps.onNext).toHaveBeenCalledTimes(1);
  });

  test('calls onNavigateFeature with current step feature', () => {
    render(<GuidedTour {...defaultProps} step={1} />);
    fireEvent.click(screen.getByText('View directory →'));
    expect(defaultProps.onNavigateFeature).toHaveBeenCalledWith('directory');
  });

  test('calls onSwitchLanguage on step 6', () => {
    render(<GuidedTour {...defaultProps} step={6} />);
    fireEvent.click(screen.getByText('Try a language →'));
    expect(defaultProps.onSwitchLanguage).toHaveBeenCalledTimes(1);
  });

  test('calls onSwitchRole on step 7', () => {
    render(<GuidedTour {...defaultProps} step={7} />);
    fireEvent.click(screen.getByText('Try a role →'));
    expect(defaultProps.onSwitchRole).toHaveBeenCalledTimes(1);
  });

  test('calls onOpenSecurity on step 9', () => {
    render(<GuidedTour {...defaultProps} step={9} />);
    fireEvent.click(screen.getByText('Finish & explore →'));
    expect(defaultProps.onOpenSecurity).toHaveBeenCalledTimes(1);
  });

  test('calls onComplete on last step', () => {
    render(<GuidedTour {...defaultProps} step={9} />);
    fireEvent.click(screen.getByText('Finish & explore →'));
    expect(defaultProps.onComplete).toHaveBeenCalledTimes(1);
  });

  test('does not call onComplete on non-last step', () => {
    render(<GuidedTour {...defaultProps} step={5} />);
    fireEvent.click(screen.getByText(/→$/));
    expect(defaultProps.onComplete).not.toHaveBeenCalled();
  });

  test('renders step indicators (10 dots)', () => {
    const { container } = render(<GuidedTour {...defaultProps} step={3} />);
    const dots = container.querySelectorAll('.h-1\\.5');
    expect(dots.length).toBe(10);
  });

  test('shows "Finish & explore →" on last step', () => {
    render(<GuidedTour {...defaultProps} step={9} />);
    expect(screen.getByText('Finish & explore →')).toBeInTheDocument();
  });
});
