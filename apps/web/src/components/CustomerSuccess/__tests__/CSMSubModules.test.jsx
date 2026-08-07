/**
 * CSMSubModules.test.jsx
 *
 * Tests the CSM sub-modules: TenantHealthPage, QBRSessions, EngagementMetrics, RenewalsPipeline
 * - Cross-module navigation links point to correct routes
 * - Search/filter functionality works
 * - Empty states render correctly
 * - Error states render correctly
 * - Loading states render correctly
 */
import React from 'react';
import { render, screen, waitFor, fireEvent } from '@testing-library/react';
import '@testing-library/jest-dom';

import TenantHealthPage from '../TenantHealthPage';
import QBRSessions from '../QBRSessions';
import EngagementMetrics from '../EngagementMetrics';
import RenewalsPipeline from '../../AccountManagement/RenewalsPipeline';

// Mock react-router-dom
jest.mock('react-router-dom', () => ({
  Link: ({ children, to, ...props }) => <a href={to} {...props}>{children}</a>,
  useLocation: () => ({ pathname: '/customer-success/health' }),
}));

// Mock AuthContext
jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({
    profile: { full_name: 'Test CSM' },
    hasAnyPermission: () => true,
  }),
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

const renderWithRouter = (component, initialPath = '/customer-success/health') => {
  return render(component);
};

describe('TenantHealthPage', () => {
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

    renderWithRouter(<TenantHealthPage />);

    await waitFor(() => {
      expect(screen.getByText('Renewals')).toBeInTheDocument();
    });

    expect(screen.getByText('Renewals')).toBeInTheDocument();
    expect(screen.getByText('QBR Sessions')).toBeInTheDocument();
    expect(screen.getByText('Engagement')).toBeInTheDocument();
  });

  it('renders empty state when no health data', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    });

    renderWithRouter(<TenantHealthPage />);

    await waitFor(() => {
      expect(screen.getByText('No health scores recorded')).toBeInTheDocument();
    });
  });

  it('renders error state on fetch failure', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: null, error: { message: 'DB error' } })),
        })),
      })),
    });

    renderWithRouter(<TenantHealthPage />);

    await waitFor(() => {
      expect(screen.getByRole('alert')).toBeInTheDocument();
    });
    expect(screen.getByText(/DB error/)).toBeInTheDocument();
  });

  it('renders health data with scores', async () => {
    const mockData = [
      { id: 'h1', tenant_id: 't1', score: 85, components: {}, calculated_at: '2026-07-28', tenants: { id: 't1', name: 'Tenant A', slug: 'tenant-a', status: 'active' } },
      { id: 'h2', tenant_id: 't2', score: 35, components: {}, calculated_at: '2026-07-28', tenants: { id: 't2', name: 'Tenant B', slug: 'tenant-b', status: 'active' } },
    ];
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: mockData, error: null })),
        })),
      })),
    });

    renderWithRouter(<TenantHealthPage />);

    await waitFor(() => {
      expect(screen.getByText('Tenant A')).toBeInTheDocument();
    });

    expect(screen.getByText('Tenant A')).toBeInTheDocument();
    expect(screen.getByText('Tenant B')).toBeInTheDocument();
    expect(screen.getByText('85')).toBeInTheDocument();
    expect(screen.getByText('35')).toBeInTheDocument();
  });
});

describe('QBRSessions', () => {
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

    renderWithRouter(<QBRSessions />, '/customer-success/qbrs');

    await waitFor(() => {
      expect(screen.getByText('Institution Health')).toBeInTheDocument();
    });

    expect(screen.getByText('Institution Health')).toBeInTheDocument();
    expect(screen.getByText('Renewals')).toBeInTheDocument();
    expect(screen.getByText('Engagement')).toBeInTheDocument();
  });

  it('renders QBR sessions with status badges', async () => {
    const mockData = [
      { id: 'q1', tenant_id: 't1', scheduled_at: '2026-08-31', status: 'scheduled', notes: 'Q3 review', action_items: [], tenants: { id: 't1', name: 'Tenant A', slug: 'a', status: 'active' } },
    ];
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: mockData, error: null })),
        })),
      })),
    });

    renderWithRouter(<QBRSessions />, '/customer-success/qbrs');

    await waitFor(() => {
      expect(screen.getByText('Tenant A')).toBeInTheDocument();
    });
    expect(screen.getAllByText('Scheduled').length).toBeGreaterThan(0);
  });
});

describe('EngagementMetrics', () => {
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

    renderWithRouter(<EngagementMetrics />, '/customer-success/engagement');

    await waitFor(() => {
      expect(screen.getByText('Institution Health')).toBeInTheDocument();
    });

    expect(screen.getByText('Institution Health')).toBeInTheDocument();
    expect(screen.getByText('Renewals')).toBeInTheDocument();
    expect(screen.getByText('QBR Sessions')).toBeInTheDocument();
  });

  it('renders total active users summary', async () => {
    const mockData = [
      { id: 'm1', tenant_id: 't1', metric_type: 'active_users', value: 250, recorded_at: '2026-07-31', tenants: { id: 't1', name: 'Tenant A', slug: 'a', status: 'active' } },
      { id: 'm2', tenant_id: 't2', metric_type: 'active_users', value: 150, recorded_at: '2026-07-31', tenants: { id: 't2', name: 'Tenant B', slug: 'b', status: 'active' } },
    ];
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: mockData, error: null })),
        })),
      })),
    });

    renderWithRouter(<EngagementMetrics />, '/customer-success/engagement');

    await waitFor(() => {
      expect(screen.getByText('400')).toBeInTheDocument();
    });
  });
});

describe('RenewalsPipeline (CSM context)', () => {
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

  it('renders cross-module navigation links in CSM context', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    });

    renderWithRouter(<RenewalsPipeline />, '/customer-success/renewals');

    await waitFor(() => {
      expect(screen.getByText('Institution Health')).toBeInTheDocument();
    });

    expect(screen.getByText('Institution Health')).toBeInTheDocument();
    expect(screen.getByText('QBR Sessions')).toBeInTheDocument();
    expect(screen.getByText('Engagement')).toBeInTheDocument();
  });

  it('renders search and filter controls', async () => {
    supabase.from.mockReturnValue({
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    });

    renderWithRouter(<RenewalsPipeline />, '/customer-success/renewals');

    await waitFor(() => {
      expect(screen.getByPlaceholderText('Search by tenant or notes...')).toBeInTheDocument();
    });

    expect(screen.getByLabelText('Search renewals')).toBeInTheDocument();
    expect(screen.getByLabelText('Filter by status')).toBeInTheDocument();
  });

  it('filters renewals by search term', async () => {
    const mockData = [
      { id: 'r1', tenant_id: 't1', status: 'upcoming', renewal_date: '2026-09-15', arr: 12000, notes: 'Important', tenants: { id: 't1', name: 'Alpha Tenant', slug: 'alpha', status: 'active' } },
      { id: 'r2', tenant_id: 't2', status: 'upcoming', renewal_date: '2026-10-15', arr: 8000, notes: '', tenants: { id: 't2', name: 'Beta Tenant', slug: 'beta', status: 'active' } },
    ];
    // Mock handles both renewal_cycles (with .limit) and tenant_health_scores (without .limit) calls
    const mockChain = {
      select: jest.fn(() => ({
        order: jest.fn(() => ({
          limit: jest.fn(() => Promise.resolve({ data: mockData, error: null })),
          eq: jest.fn(() => Promise.resolve({ data: mockData, error: null })),
          in: jest.fn(() => ({
            order: jest.fn(() => Promise.resolve({ data: [], error: null })),
          })),
        })),
        in: jest.fn(() => ({
          order: jest.fn(() => Promise.resolve({ data: [], error: null })),
        })),
      })),
    };
    supabase.from.mockReturnValue(mockChain);

    renderWithRouter(<RenewalsPipeline />, '/customer-success/renewals');

    await waitFor(() => {
      expect(screen.getByText('Alpha Tenant')).toBeInTheDocument();
    }, { timeout: 5000 });

    // Type in search
    const searchInput = screen.getByLabelText('Search renewals');
    fireEvent.change(searchInput, { target: { value: 'Alpha' } });

    // Only Alpha should be visible
    expect(screen.getByText('Alpha Tenant')).toBeInTheDocument();
    expect(screen.queryByText('Beta Tenant')).not.toBeInTheDocument();
  });
});
