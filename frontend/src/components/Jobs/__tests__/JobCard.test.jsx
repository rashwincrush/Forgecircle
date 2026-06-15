/**
 * @fileoverview Unit tests for JobCard component
 * Covers: render, expired state, quick link, manage link, view details
 * Personas: @QAEngineer + @UIUXAudit
 */

import React from 'react';
import { render, screen } from '@testing-library/react';
import renderer from 'react-test-renderer';
import JobCard from '../JobCard';

jest.mock('react-router-dom', () => ({
  Link: ({ children, to }) => <a href={to}>{children}</a>,
}));

const mockJob = {
  id: 'job-1',
  title: 'Senior Engineer',
  company_name: 'Acme Corp',
  location: 'Remote',
  description: 'Build great things.',
  posted_by: 'user-1',
  created_by: 'user-1',
  __auth_user_id: 'user-1',
  application_url: 'https://example.com/apply',
  deadline: '2026-12-31T00:00:00Z',
  status: 'active',
  is_approved: true,
  is_active: true,
  is_rejected: false,
};

describe('JobCard', () => {
  test('renders job title and company', () => {
    render(<JobCard row={mockJob} role="alumni" />);
    expect(screen.getByText('Senior Engineer')).toBeInTheDocument();
    expect(screen.getByText('Acme Corp')).toBeInTheDocument();
  });

  test('shows Live badge for active job', () => {
    render(<JobCard row={mockJob} role="alumni" />);
    expect(screen.getByText('Live')).toBeInTheDocument();
  });

  test('shows Closed badge for expired job', () => {
    const expiredJob = { ...mockJob, deadline: '2020-01-01T00:00:00Z' };
    render(<JobCard row={expiredJob} role="alumni" />);
    expect(screen.getByText('Closed')).toBeInTheDocument();
  });

  test('shows quick link apply button for jobs with external URL', () => {
    render(<JobCard row={mockJob} role="alumni" />);
    expect(screen.getByText('Click here to apply')).toBeInTheDocument();
  });

  test('shows View details link for in-app jobs without external URL', () => {
    const inAppJob = { ...mockJob, application_url: null };
    render(<JobCard row={inAppJob} role="alumni" />);
    expect(screen.getByText('View details')).toBeInTheDocument();
  });

  test('shows Manage listing for in-app job owner', () => {
    const inAppJob = { ...mockJob, application_url: null };
    render(<JobCard row={inAppJob} role="admin" />);
    expect(screen.getByText('Manage listing')).toBeInTheDocument();
  });

  test('shows Applications closed button for expired in-app non-owner', () => {
    const expiredJob = { ...mockJob, deadline: '2020-01-01T00:00:00Z', application_url: null, posted_by: 'other-user', created_by: 'other-user' };
    render(<JobCard row={expiredJob} role="alumni" />);
    expect(screen.getByText('Applications closed')).toBeInTheDocument();
  });

  test('snapshot matches for active quick-link job', () => {
    const tree = renderer.create(<JobCard row={mockJob} role="alumni" />).toJSON();
    expect(tree).toMatchSnapshot();
  });
});
