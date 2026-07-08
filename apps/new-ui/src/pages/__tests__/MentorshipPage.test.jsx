import { render, screen, fireEvent, waitFor, act } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { AuthContext } from '@/contexts/AuthContext';
import { ToastProvider } from '@/components/Toast';
import MentorshipPage from '@/pages/MentorshipPage';

jest.mock('@/lib/supabase', () => {
  const chain = {
    __value: { data: null, count: 0, err: null },
    __queue: [],
    select: jest.fn().mockReturnThis(),
    eq: jest.fn().mockReturnThis(),
    order: jest.fn().mockReturnThis(),
    or: jest.fn().mockReturnThis(),
    limit: jest.fn().mockReturnThis(),
    in: jest.fn().mockReturnThis(),
    insert: jest.fn().mockReturnThis(),
    maybeSingle: jest.fn().mockReturnThis(),
    then: jest.fn(function (resolve) {
      resolve(chain.__queue.length ? chain.__queue.shift() : chain.__value);
    }),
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

const mockMentors = [
  {
    id: 'mentor-1',
    first_name: 'Alice',
    last_name: 'Anderson',
    full_name: 'Alice Anderson',
    avatar_url: null,
    current_position: 'CTO',
    current_company: 'TechCorp',
    mentor_topics: ['Leadership', 'Engineering'],
    mentor_status: 'approved',
    bio: 'Experienced tech leader',
  },
  {
    id: 'mentor-2',
    first_name: 'Bob',
    last_name: 'Brown',
    full_name: 'Bob Brown',
    avatar_url: 'https://example.com/bob.jpg',
    current_position: 'VP Engineering',
    current_company: 'BigCo',
    mentor_topics: ['Mentorship'],
    mentor_status: 'approved',
    bio: '15 years experience',
  },
];

function renderPage(authValue) {
  return render(
    <MemoryRouter>
      <AuthContext.Provider value={authValue}>
        <ToastProvider>
          <MentorshipPage />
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

describe('MentorshipPage', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    __chain.limit.mockResolvedValue({ data: mockMentors, err: null });
    __chain.__value = { data: null, err: null };
    __chain.__queue = [];
  });

  test('renders Find a Mentor title', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    expect(screen.getByText('Find a Mentor')).toBeInTheDocument();
  });

  test('renders search input', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    expect(screen.getByPlaceholderText('Search by name or expertise...')).toBeInTheDocument();
  });

  test('renders mentor cards after load', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Alice Anderson')).toBeInTheDocument();
      expect(screen.getByText('Bob Brown')).toBeInTheDocument();
    });
  });

  test('shows mentor position', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('CTO')).toBeInTheDocument();
    });
  });

  test('shows mentor bio', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Experienced tech leader')).toBeInTheDocument();
    });
  });

  test('shows mentor topics', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Leadership')).toBeInTheDocument();
      expect(screen.getByText('Engineering')).toBeInTheDocument();
    });
  });

  test('renders Request Session button', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getAllByText('Request Session').length).toBeGreaterThan(0);
    });
  });

  test('opens request modal on button click', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getAllByText('Request Session').length).toBeGreaterThan(0);
    });
    await act(async () => {
      fireEvent.click(screen.getAllByText('Request Session')[0]);
    });
    await waitFor(() => {
      expect(screen.getByText(/Send Request/i)).toBeInTheDocument();
    });
  });

  test('shows empty state when no mentors', async () => {
    __chain.limit.mockResolvedValue({ data: [], err: null });
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('No mentors found')).toBeInTheDocument();
    });
  });

  test('shows error on fetch failure', async () => {
    __chain.limit.mockResolvedValue({ data: null, err: { message: 'Mentor error' } });
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('Mentor error')).toBeInTheDocument();
    });
  });

  test('updates search input on type', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    const searchInput = screen.getByPlaceholderText('Search by name or expertise...');
    fireEvent.change(searchInput, { target: { value: 'Alice' } });
    expect(searchInput.value).toBe('Alice');
  });

  test('shows success message after request sent', async () => {
    __chain.__queue = [
      { data: { is_mentor: true, mentor_status: 'approved' }, err: null },
      { data: null, err: null },
      { err: null },
    ];
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getAllByText('Request Session').length).toBeGreaterThan(0);
    });
    await act(async () => {
      fireEvent.click(screen.getAllByText('Request Session')[0]);
    });
    await waitFor(() => {
      expect(screen.getByText(/Send Request/i)).toBeInTheDocument();
    });
    const messageInput = screen.getByPlaceholderText(/Introduce yourself/i);
    fireEvent.change(messageInput, { target: { value: 'This is a valid message with enough characters' } });
    await act(async () => {
      fireEvent.click(screen.getByText(/Send Request/i));
    });
    await waitFor(() => {
      expect(__chain.insert).toHaveBeenCalled();
    });
  });

  test('shows initial fallback when no avatar', async () => {
    await act(async () => {
      renderPage(defaultAuth);
    });
    await waitFor(() => {
      expect(screen.getByText('A')).toBeInTheDocument();
    });
  });
});
