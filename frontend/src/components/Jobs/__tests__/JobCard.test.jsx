/**
 * @fileoverview Unit tests for JobCard component
 * Covers: render, expired state, quick link, manage link, view details
 * Personas: @QAEngineer + @UIUXAudit
 */

import React from 'react';
import { render, screen } from '@testing-library/react';
import { BrowserRouter } from 'react-router-dom';
import JobCard from '../JobCard';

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
};

function renderWithRouter(ui) {
  return render(<BrowserRouter>{ui}</BrowserRouter>);
}

describe('JobCard', () => {
  test('renders job title and company', () => {
    renderWithRouter(<JobCard row={mockJob} role="alumni" />);
    expect(screen.getByText('Senior Engineer')).toBeInTheDocument();
    expect(screen.getByText('Acme Corp')).toBeInTheDocument();
  });

  test('shows Live badge for active job', () => {
    renderWithRouter(<JobCard row={mockJob} role="alumni" />);
    expect(screen.getByText('Live')).toBeInTheDocument();
  });

  test('shows Closed badge for expired job', () => {
    const expiredJob = { ...mockJob, deadline: '2020-01-01T00:00:00Z' };
    renderWithRouter(<JobCard row={expiredJob} role="alumni" />);
    expect(screen.getByText('Closed')).toBeInTheDocument();
  });

  test('shows quick link apply button for jobs with external URL', () => {
    renderWithRouter(<JobCard row={mockJob} role="alumni" />);
    expect(screen.getByText('Click here to apply')).toBeInTheDocument();
  });

  test('shows View details link for in-app jobs without external URL', () => {
    const inAppJob = { ...mockJob, application_url: null };
    renderWithRouter(<JobCard row={inAppJob} role="alumni" />);
    expect(screen.getByText('View details')).toBeInTheDocument();
  });

  test('shows Manage listing for job owner', () => {
    renderWithRouter(<JobCard row={mockJob} role="admin" />);
    expect(screen.getByText('Manage listing')).toBeInTheDocument();
  });

  test('shows Applications closed button for expired non-owner', () => {
    const expiredJob = { ...mockJob, deadline: '2020-01-01T00:00:00Z', application_url: null };
    renderWithRouter(<JobCard row={expiredJob} role="alumni" />);
    expect(screen.getByText('Applications closed')).toBeInTheDocument();
  });

  test(' PropTypes do not throw in production', () => {
    // This test primarily validates the component mounts without PropTypes warnings in test
    const consoleError = jest.spyOn(console, 'error').mockImplementation(() => {});
    renderWithRouter(<JobCard row={mockJob} role="alumni" />);
    expect(consoleError).not.toHaveBeenCalled();
    consoleError.mockRestore();
  });
});
