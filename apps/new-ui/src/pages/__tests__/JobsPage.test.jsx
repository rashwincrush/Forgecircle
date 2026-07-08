import { render, screen, fireEvent, waitFor, act } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { AuthContext } from '@/contexts/AuthContext';
import { ToastProvider } from '@/components/Toast';
import JobsPage from '@/pages/JobsPage';

jest.mock('@/lib/supabase', () => {
  const chain = {
    __value: { data: null, count: 0, err: null },
    select: jest.fn().mockReturnThis(),
    eq: jest.fn().mockReturnThis(),
    order: jest.fn().mockReturnThis(),
    or: jest.fn().mockReturnThis(),
    limit: jest.fn().mockReturnThis(),
    in: jest.fn().mockReturnThis(),
    delete: jest.fn().mockReturnThis(),
    insert: jest.fn().mockReturnThis(),
    upsert: jest.fn().mockReturnThis(),
    maybeSingle: jest.fn().mockReturnThis(),
    then: jest.fn(function (resolve) { resolve(chain.__value); }),
  };
  return {
    supabase: {
      from: jest.fn(() => chain),
      __chain: chain,
    },
  };
});

const _mod = require('@/lib/supabase');
const __chain = _mod.supabase.__chain;

const mockUser = { id: 'user-1', email: 'test@example.com' };

const mockJobs = [
  {
    id: 'job-1',
    title: 'Senior Engineer',
    company_name: 'Acme Corp',
    location: 'NYC',
    job_type: 'Full-time',
    description: 'Great role',
    salary_range: '$100k-$150k',
    expires_at: '2099-12-31',
    created_at: '2024-01-01',
  },
  {
    id: 'job-2',
    title: 'Product Manager',
    company_name: 'Tech Inc',
    location: 'SF',
    job_type: 'Full-time',
    description: 'PM role',
    salary_range: '$120k-$180k',
    expires_at: '2099-11-30',
    created_at: '2024-01-02',
  },
];

function renderPage(authValue) {
  return render(
    <MemoryRouter>
      <AuthContext.Provider value={authValue}>
        <ToastProvider>
          <JobsPage />
        </ToastProvider>
      </AuthContext.Provider>
    </MemoryRouter>
  );
}

const defaultAuth = {
  user: mockUser,
  profile: { first_name: 'Test' },
  loading: false,
  isAuthenticated: true,
  role: 'alumni',
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

describe('JobsPage', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    __chain.limit.mockResolvedValue({ data: mockJobs, err: null });
    __chain.__value = { data: null, err: null };
  });

  test('renders Job Board title', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    expect(screen.getByText('Job Board')).toBeInTheDocument();
  });

  test('renders search input', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    expect(screen.getByPlaceholderText('Search jobs or companies...')).toBeInTheDocument();
  });

  test('renders job type filter', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    expect(screen.getByText('All types')).toBeInTheDocument();
  });

  test('renders job cards after load', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Senior Engineer')).toBeInTheDocument();
      expect(screen.getByText('Product Manager')).toBeInTheDocument();
    });
  });

  test('shows company name', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Acme Corp')).toBeInTheDocument();
    });
  });

  test('shows location', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('NYC')).toBeInTheDocument();
    });
  });

  test('shows salary range', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('$100k-$150k')).toBeInTheDocument();
    });
  });

  test('shows empty state when no jobs', async () => {
    __chain.limit.mockResolvedValue({ data: [], err: null });
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('No jobs found')).toBeInTheDocument();
    });
  });

  test('shows error on fetch failure', async () => {
    __chain.limit.mockResolvedValue({ data: null, err: { message: 'Jobs error' } });
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Jobs error')).toBeInTheDocument();
    });
  });

  test('renders Save button for jobs', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getAllByLabelText(/Bookmark/i).length).toBeGreaterThan(0);
    });
  });

  test('renders Apply button for jobs', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getAllByText('Apply Now').length).toBeGreaterThan(0);
    });
  });

  test('calls insert on save job', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Senior Engineer')).toBeInTheDocument();
    });
    const saveButtons = screen.getAllByLabelText(/Bookmark/i);
    await act(async () => {
      fireEvent.click(saveButtons[0]);
    });
    await waitFor(() => {
      expect(__chain.insert).toHaveBeenCalled();
    });
  });

  test('calls insert on apply job', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getAllByText('Apply Now').length).toBeGreaterThan(0);
    });
    await act(async () => {
      fireEvent.click(screen.getAllByText('Apply Now')[0]);
    });
    await waitFor(() => {
      expect(__chain.insert).toHaveBeenCalled();
    });
  });

  test('rolls back on save error', async () => {
    __chain.__value = { err: { message: 'Save failed' } };
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getAllByLabelText(/Bookmark/i).length).toBeGreaterThan(0);
    });
    await act(async () => {
      fireEvent.click(screen.getAllByLabelText(/Bookmark/i)[0]);
    });
    await waitFor(() => {
      expect(screen.getByText('Save failed')).toBeInTheDocument();
    });
  });

  test('rolls back on apply error', async () => {
    __chain.__value = { err: { message: 'Apply failed' } };
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getAllByText('Apply Now').length).toBeGreaterThan(0);
    });
    await act(async () => {
      fireEvent.click(screen.getAllByText('Apply Now')[0]);
    });
    await waitFor(() => {
      expect(screen.getByText('Apply failed')).toBeInTheDocument();
    });
  });

  test('updates search input on type', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    const searchInput = screen.getByPlaceholderText('Search jobs or companies...');
    fireEvent.change(searchInput, { target: { value: 'Engineer' } });
    expect(searchInput.value).toBe('Engineer');
  });

  test('shows job type options in select', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    expect(screen.getByText('Full-time')).toBeInTheDocument();
    expect(screen.getByText('Part-time')).toBeInTheDocument();
    expect(screen.getByText('Contract')).toBeInTheDocument();
    expect(screen.getByText('Internship')).toBeInTheDocument();
    expect(screen.getByText('Remote')).toBeInTheDocument();
  });
});
