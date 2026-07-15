/**
 * @fileoverview Unit tests for PublicProfilePreview
 * Covers: loading state, not_public error, generic error, successful render
 * Personas: @UIUXAudit + @QAEngineer
 */

import React from 'react';
import { render, screen, waitFor } from '@testing-library/react';
import PublicProfilePreview from '../PublicProfilePreview';

const mockFrom = jest.fn();

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    from: (...args) => mockFrom(...args),
  },
}));

jest.mock('../../../utils/logger', () => ({
  error: () => {},
  info: () => {},
  warn: () => {},
}));

jest.mock('../../../services/socialLinks', () => ({
  loadProfileSocialLinks: jest.fn(() => Promise.resolve({})),
}));

describe('PublicProfilePreview', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('shows loading state initially', () => {
    mockFrom.mockReturnValue({
      select: () => ({ eq: () => ({ maybeSingle: () => new Promise(() => {}) }) }),
    });

    render(<PublicProfilePreview userId="user-123" />);

    expect(screen.getByText(/loading public profile preview/i)).toBeInTheDocument();
  });

  test('shows not_public message when profile is not in directory', async () => {
    mockFrom.mockReturnValue({
      select: () => ({ eq: () => ({ maybeSingle: () => Promise.resolve({ data: null, error: null }) }) }),
    });

    render(<PublicProfilePreview userId="user-123" />);

    await waitFor(() => {
      expect(screen.getByText(/your profile isn't public yet/i)).toBeInTheDocument();
    });
  });

  test('shows generic error when supabase throws', async () => {
    mockFrom.mockReturnValue({
      select: () => ({ eq: () => ({ maybeSingle: () => Promise.resolve({ data: null, error: { message: 'DB error' } }) }) }),
    });

    render(<PublicProfilePreview userId="user-123" />);

    await waitFor(() => {
      expect(screen.getByText(/unable to load public profile view/i)).toBeInTheDocument();
    });
  });

  test('renders public profile when data is found', async () => {
    mockFrom.mockReturnValue({
      select: () => ({
        eq: () => ({
          maybeSingle: () => Promise.resolve({
            data: {
              id: 'user-123',
              full_name: 'Alice Smith',
              first_name: 'Alice',
              last_name: 'Smith',
              current_job_title: 'Senior Engineer',
              company_name: 'TechCorp',
              about: 'Experienced software engineer.',
              location: 'New York, NY',
              avatar_url: null,
              skills: ['JavaScript', 'React'],
            },
            error: null,
          }),
        }),
      }),
    });

    render(<PublicProfilePreview userId="user-123" />);

    await waitFor(() => {
      expect(screen.getByText('Alice Smith')).toBeInTheDocument();
    });

    expect(screen.getByText(/senior engineer at techcorp/i)).toBeInTheDocument();
    expect(screen.getByText(/experienced software engineer/i)).toBeInTheDocument();
    expect(screen.getByText('JavaScript')).toBeInTheDocument();
    expect(screen.getByText('React')).toBeInTheDocument();
  });

  test('renders fallback for missing profile data', async () => {
    mockFrom.mockReturnValue({
      select: () => ({
        eq: () => ({
          maybeSingle: () => Promise.resolve({
            data: {
              id: 'user-456',
              full_name: '',
              first_name: '',
              last_name: '',
            },
            error: null,
          }),
        }),
      }),
    });

    render(<PublicProfilePreview userId="user-456" />);

    await waitFor(() => {
      expect(screen.getByText('Unknown')).toBeInTheDocument();
    });
  });
});
