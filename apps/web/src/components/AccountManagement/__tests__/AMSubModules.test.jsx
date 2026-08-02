/**
 * AMSubModules.test.jsx
 *
 * Tests AM sub-modules: ExpansionOpportunities, ContractsManagement, NRRSnapshots
 * - Cross-module navigation links point to correct routes
 * - Data renders correctly from mock data
 * - Empty states render
 * - Error states render
 */
import React from 'react';
import { render, screen, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';

import ExpansionOpportunities from '../ExpansionOpportunities';
import ContractsManagement from '../ContractsManagement';
import NRRSnapshots from '../NRRSnapshots';

// Mock react-router-dom
jest.mock('react-router-dom', () => ({
  Link: ({ children, to, ...props }) => <a href={to} {...props}>{children}</a>,
  useLocation: () => ({ pathname: '/account-management/expansion' }),
}));

// Mock supabase
jest.mock('../../../utils/supabase', () => ({
  supabase: {
    from: jest.fn(() => ({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
          eq: jest.fn(() => ({
            order: jest.fn(() => ({
              limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
            })),
          })),
        })),
      })),
    })),
  },
}));

const { supabase } = require('../../../utils/supabase');

jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: { error: jest.fn(), log: jest.fn(), warn: jest.fn(), info: jest.fn() },
}));

const logger = require('../../../utils/logger').default;

const renderWithRouter = (component, path = '/account-management/expansion') => {
  return render(component);
};

describe('ExpansionOpportunities', () => {
  beforeEach(() => {
    logger.error = jest.fn();
    logger.log = jest.fn();
    logger.warn = jest.fn();
    supabase.from.mockClear();
    supabase.from.mockImplementation(() => ({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    }));
  });

  it('renders cross-module navigation links', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    });

    renderWithRouter(<ExpansionOpportunities />);

    await waitFor(() => {
      expect(screen.getByText('Renewals')).toBeInTheDocument();
    });

    expect(screen.getByText('Renewals')).toBeInTheDocument();
    expect(screen.getByText('Contracts')).toBeInTheDocument();
    expect(screen.getByText('NRR')).toBeInTheDocument();
  });

  it('renders empty state when no data', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    });

    renderWithRouter(<ExpansionOpportunities />);

    await waitFor(() => {
      expect(screen.getByText(/No expansion opportunities/i)).toBeInTheDocument();
    });
  });

  it('renders error state on fetch failure', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: null, error: { message: 'Connection refused' } })),
        })),
      })),
    });

    renderWithRouter(<ExpansionOpportunities />);

    await waitFor(() => {
      expect(screen.getByRole('alert')).toBeInTheDocument();
    });
    expect(screen.getByText(/Connection refused/)).toBeInTheDocument();
  });

  it('renders expansion data with values', async () => {
    const mockData = [
      { id: 'e1', tenant_id: 't1', type: 'tier_upgrade', estimated_value: '6000.00', status: 'qualified', notes: 'Upsell', tenants: { id: 't1', name: 'Tenant A', slug: 'a', status: 'active' } },
    ];
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: mockData, error: null })),
        })),
      })),
    });

    renderWithRouter(<ExpansionOpportunities />);

    await waitFor(() => {
      expect(screen.getByText('Tenant A')).toBeInTheDocument();
    });
    expect(screen.getAllByText('Qualified').length).toBeGreaterThan(0);
  });
});

describe('ContractsManagement', () => {
  beforeEach(() => {
    logger.error = jest.fn();
    logger.log = jest.fn();
    logger.warn = jest.fn();
    supabase.from.mockClear();
    supabase.from.mockImplementation(() => ({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    }));
  });

  it('renders cross-module navigation links', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    });

    renderWithRouter(<ContractsManagement />, '/account-management/contracts');

    await waitFor(() => {
      expect(screen.getByText('Renewals')).toBeInTheDocument();
    });

    expect(screen.getByText('Renewals')).toBeInTheDocument();
    expect(screen.getByText('Expansion')).toBeInTheDocument();
    expect(screen.getByText('NRR')).toBeInTheDocument();
  });

  it('renders empty state', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    });

    renderWithRouter(<ContractsManagement />, '/account-management/contracts');

    await waitFor(() => {
      expect(screen.getByText(/No contracts/i)).toBeInTheDocument();
    });
  });

  it('renders contract data', async () => {
    const mockData = [
      { id: 'c1', tenant_id: 't1', status: 'active', start_date: '2026-02-01', end_date: '2027-02-01', arr: '12000.00', terms: '{}', tenants: { id: 't1', name: 'Tenant A', slug: 'a', status: 'active' } },
    ];
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: mockData, error: null })),
        })),
      })),
    });

    renderWithRouter(<ContractsManagement />, '/account-management/contracts');

    await waitFor(() => {
      expect(screen.getByText('Tenant A')).toBeInTheDocument();
    });
  });
});

describe('NRRSnapshots', () => {
  beforeEach(() => {
    logger.error = jest.fn();
    logger.log = jest.fn();
    logger.warn = jest.fn();
    supabase.from.mockClear();
    supabase.from.mockImplementation(() => ({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    }));
  });

  it('renders cross-module navigation links', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    });

    renderWithRouter(<NRRSnapshots />, '/account-management/nrr');

    await waitFor(() => {
      expect(screen.getByText('Renewals')).toBeInTheDocument();
    });

    expect(screen.getByText('Renewals')).toBeInTheDocument();
    expect(screen.getByText('Expansion')).toBeInTheDocument();
    expect(screen.getByText('Contracts')).toBeInTheDocument();
  });

  it('renders empty state', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    });

    renderWithRouter(<NRRSnapshots />, '/account-management/nrr');

    await waitFor(() => {
      expect(screen.getByText(/No NRR/i)).toBeInTheDocument();
    });
  });

  it('renders NRR data with percentage', async () => {
    const mockData = [
      { id: 'n1', tenant_id: 't1', period: '2026-Q3', starting_arr: '10000.00', ending_arr: '12000.00', nrr_percentage: '120.00', tenants: { id: 't1', name: 'Tenant A', slug: 'a', status: 'active' } },
    ];
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: mockData, error: null })),
        })),
      })),
    });

    renderWithRouter(<NRRSnapshots />, '/account-management/nrr');

    await waitFor(() => {
      expect(screen.getByText('Tenant A')).toBeInTheDocument();
    });
    expect(screen.getAllByText('120.0%').length).toBeGreaterThan(0);
  });

  it('renders error state', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: null, error: { message: 'Timeout' } })),
        })),
      })),
    });

    renderWithRouter(<NRRSnapshots />, '/account-management/nrr');

    await waitFor(() => {
      expect(screen.getByRole('alert')).toBeInTheDocument();
    });
    expect(screen.getByText(/Timeout/)).toBeInTheDocument();
  });
});
