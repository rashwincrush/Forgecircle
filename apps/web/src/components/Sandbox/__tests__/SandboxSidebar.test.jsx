/* eslint-disable testing-library/no-node-access, testing-library/no-container */

/**
 * SandboxSidebar.test.jsx
 *
 * Tests the sandbox sidebar:
 * - Shows active features based on role
 * - Shows crown jewels (locked) section
 * - Calls onSelectFeature when a feature is clicked
 * - Highlights active feature
 */
import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import '@testing-library/jest-dom';

import SandboxSidebar from '../SandboxSidebar';

// Mock react-i18next
jest.mock('react-i18next', () => ({
  useTranslation: () => ({
    t: (key, options) => {
      const map = {
        'sandbox.nav.crownJewels': 'Crown Jewels',
        'sandbox.nav.advancedAnalytics': 'Advanced Analytics',
        'sandbox.nav.bulkEmail': 'Bulk Email Campaigns',
        'sandbox.nav.customBranding': 'Custom Branding',
        'sandbox.nav.apiKeys': 'API Keys & Webhooks',
        'sandbox.nav.multiCampus': 'Multi-campus Management',
        'sandbox.nav.availableInPaid': 'Available in paid plans',
        'sandbox.nav.dashboard': 'nav.dashboard',
        'sandbox.nav.alumniDirectory': 'nav.directory',
        'sandbox.nav.home': 'common.explore',
      };
      if (map[key]) return map[key];
      if (options && typeof options.defaultValue === 'string') return options.defaultValue;
      return key;
    },
  }),
}));

describe('SandboxSidebar', () => {
  test('renders Explore section header', () => {
    render(<SandboxSidebar activeFeature="dashboard" onSelectFeature={jest.fn()} activeRole="institute_owner" />);
    expect(screen.getByText('common.explore')).toBeInTheDocument();
  });

  test('renders Crown Jewels section header', () => {
    render(<SandboxSidebar activeFeature="dashboard" onSelectFeature={jest.fn()} activeRole="institute_owner" />);
    expect(screen.getByText('Crown Jewels')).toBeInTheDocument();
  });

  test('shows dashboard feature for institute_owner', () => {
    render(<SandboxSidebar activeFeature="dashboard" onSelectFeature={jest.fn()} activeRole="institute_owner" />);
    expect(screen.getByText('nav.dashboard')).toBeInTheDocument();
  });

  test('does NOT show dashboard feature for alumni role', () => {
    render(<SandboxSidebar activeFeature="directory" onSelectFeature={jest.fn()} activeRole="alumni" />);
    expect(screen.queryByText('nav.dashboard')).not.toBeInTheDocument();
  });

  test('shows directory feature for alumni role', () => {
    render(<SandboxSidebar activeFeature="directory" onSelectFeature={jest.fn()} activeRole="alumni" />);
    expect(screen.getByText('nav.directory')).toBeInTheDocument();
  });

  test('shows all 5 crown jewels', () => {
    render(<SandboxSidebar activeFeature="dashboard" onSelectFeature={jest.fn()} activeRole="institute_owner" />);
    expect(screen.getByText('Advanced Analytics')).toBeInTheDocument();
    expect(screen.getByText('Bulk Email Campaigns')).toBeInTheDocument();
    expect(screen.getByText('Custom Branding')).toBeInTheDocument();
    expect(screen.getByText('API Keys & Webhooks')).toBeInTheDocument();
    expect(screen.getByText('Multi-campus Management')).toBeInTheDocument();
  });

  test('crown jewels show lock icon', () => {
    render(<SandboxSidebar activeFeature="dashboard" onSelectFeature={jest.fn()} activeRole="institute_owner" />);
    const locks = screen.getAllByText('🔒');
    expect(locks.length).toBe(5);
  });

  test('calls onSelectFeature when a feature is clicked', () => {
    const onSelect = jest.fn();
    render(<SandboxSidebar activeFeature="dashboard" onSelectFeature={onSelect} activeRole="institute_owner" />);
    fireEvent.click(screen.getByText('nav.directory'));
    expect(onSelect).toHaveBeenCalledWith('directory');
  });

  test('highlights active feature with blue styling', () => {
    render(<SandboxSidebar activeFeature="directory" onSelectFeature={jest.fn()} activeRole="alumni" />);
    const activeButton = screen.getByText('nav.directory').closest('button');
    expect(activeButton.className).toMatch(/bg-blue-50/);
  });

  test('crown jewels are not clickable (no button, just div)', () => {
    render(<SandboxSidebar activeFeature="dashboard" onSelectFeature={jest.fn()} activeRole="institute_owner" />);
    const analytics = screen.getByText('Advanced Analytics').closest('div');
    expect(analytics.className).toMatch(/cursor-not-allowed/);
  });

  test('shows "Available in paid plans" footer text', () => {
    render(<SandboxSidebar activeFeature="dashboard" onSelectFeature={jest.fn()} activeRole="institute_owner" />);
    expect(screen.getByText('Available in paid plans')).toBeInTheDocument();
  });
});
