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
