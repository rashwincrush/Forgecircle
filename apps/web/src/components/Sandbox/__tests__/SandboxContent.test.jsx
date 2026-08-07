/* eslint-disable testing-library/no-node-access, testing-library/no-container */

/**
 * SandboxContent.test.jsx
 *
 * Tests the sandbox content area:
 * - Shows loading spinner when no seedData
 * - Renders dashboard view with stats
 * - Renders directory view with alumni list
 * - Renders events view with events list
 * - Renders jobs view with jobs list
 * - Renders mentorship view with mentors list
 * - Renders news view with news list
 * - Defaults to dashboard for unknown feature
 */
import React from 'react';
import { render, screen } from '@testing-library/react';
import '@testing-library/jest-dom';
import SandboxContent from '../SandboxContent';

// Mock react-i18next — return English labels for sandbox keys
jest.mock('react-i18next', () => ({
  useTranslation: () => ({
    t: (key) => {
      const map = {
        'sandbox.dashboard.alumni': 'Alumni',
        'sandbox.dashboard.events': 'Events',
        'sandbox.dashboard.jobs': 'Jobs',
        'sandbox.dashboard.mentors': 'Mentors',
        'sandbox.dashboard.contributions': 'Contributions',
        'sandbox.dashboard.placement': 'Placement',
        'sandbox.dashboard.welcome': 'Welcome',
        'sandbox.dashboard.alumniSubtitle': 'Recent alumni activity',
        'sandbox.common.recentAlumni': 'Recent Alumni',
        'sandbox.common.clear': 'Clear',
        'sandbox.common.active': 'Active',
        'sandbox.common.live': 'Live',
      };
      return map[key] || key;
    },
  }),
}));

const mockSeedData = {
  alumni_data: [
    { id: 1, name: 'John Doe', email: 'john@iitb.ac.in', graduation_year: 2020, degree: 'B.Tech' },
    { id: 2, name: 'Jane Smith', email: 'jane@iitb.ac.in', graduation_year: 2019, degree: 'M.Tech' },
  ],
  events_data: [
    { id: 1, name: 'Alumni Reunion 2026', date: 'Dec 01', location: 'Mumbai', attendees: 100, type: 'reunion' },
  ],
  jobs_data: [
    { id: 1, title: 'Software Engineer', company: 'Google', location: 'Bangalore', type: 'Full-time' },
  ],
  mentorship_data: [
    { id: 1, mentor_name: 'Dr. Raj', mentee_name: 'Student A', expertise: 'AI/ML', sessions: 5 },
  ],
  news_data: [
    { id: 1, title: 'New Lab Inaugurated', date: '2026-01-15', content: 'A new AI lab was inaugurated.' },
  ],
};

describe('SandboxContent', () => {
  test('shows loading spinner when seedData is null', () => {
    const { container } = render(
      <SandboxContent activeFeature="dashboard" seedData={null} />
    );
    expect(container.querySelector('.fc-empty-state')).toBeInTheDocument();
  });

  test('renders dashboard view with stat cards', () => {
    render(
      <SandboxContent activeFeature="dashboard" seedData={mockSeedData} discipline="engineering" />
    );
    expect(screen.getByText('Alumni')).toBeInTheDocument();
    expect(screen.getByText('Events')).toBeInTheDocument();
    expect(screen.getByText('Jobs')).toBeInTheDocument();
    expect(screen.getByText('Mentors')).toBeInTheDocument();
  });

  test('dashboard shows correct alumni count', () => {
    render(
      <SandboxContent activeFeature="dashboard" seedData={mockSeedData} discipline="engineering" />
    );
    expect(screen.getByText('2')).toBeInTheDocument(); // 2 alumni
  });

  test('renders directory view with alumni names', () => {
    render(<SandboxContent activeFeature="directory" seedData={mockSeedData} />);
    expect(screen.getByText('John Doe')).toBeInTheDocument();
    expect(screen.getByText('Jane Smith')).toBeInTheDocument();
  });

  test('renders events view with event name', () => {
    render(<SandboxContent activeFeature="events" seedData={mockSeedData} />);
    expect(screen.getByText('Alumni Reunion 2026')).toBeInTheDocument();
  });

  test('renders jobs view with job title', () => {
    render(<SandboxContent activeFeature="jobs" seedData={mockSeedData} />);
    expect(screen.getByText('Software Engineer')).toBeInTheDocument();
  });

  test('renders mentorship view with mentor name', () => {
    render(<SandboxContent activeFeature="mentorship" seedData={mockSeedData} />);
    expect(screen.getByText('Dr. Raj')).toBeInTheDocument();
  });

  test('renders news view with news title', () => {
    render(<SandboxContent activeFeature="news" seedData={mockSeedData} />);
    expect(screen.getByText('New Lab Inaugurated')).toBeInTheDocument();
  });

  test('defaults to dashboard for unknown feature', () => {
    render(
      <SandboxContent activeFeature="unknown" seedData={mockSeedData} discipline="engineering" />
    );
    expect(screen.getByText('Alumni')).toBeInTheDocument();
  });

  test('handles empty seed data arrays gracefully', () => {
    const emptyData = { alumni_data: [], events_data: [], jobs_data: [], mentorship_data: [], news_data: [] };
    render(<SandboxContent activeFeature="directory" seedData={emptyData} />);
    // Should not crash — may show empty state
    expect(screen.queryByText('John Doe')).not.toBeInTheDocument();
  });
});
