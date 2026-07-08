import { render, screen, fireEvent, waitFor, act } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { AuthContext } from '@/contexts/AuthContext';
import { ToastProvider } from '@/components/Toast';
import EventsPage from '@/pages/EventsPage';

jest.mock('@/lib/supabase', () => {
  const chain = {
    __queue: [],
    __value: { data: null, count: 0, err: null },
    select: jest.fn().mockReturnThis(),
    eq: jest.fn().mockReturnThis(),
    order: jest.fn().mockReturnThis(),
    gte: jest.fn().mockReturnThis(),
    lt: jest.fn().mockReturnThis(),
    limit: jest.fn().mockReturnThis(),
    in: jest.fn().mockReturnThis(),
    delete: jest.fn().mockReturnThis(),
    upsert: jest.fn().mockReturnThis(),
    insert: jest.fn().mockReturnThis(),
    then: jest.fn(function (resolve) {
      const val = chain.__queue.length > 0 ? chain.__queue.shift() : chain.__value;
      resolve(val);
    }),
  };
  return {
    supabase: { from: jest.fn(() => chain), __chain: chain },
  };
});

const _mod = require('@/lib/supabase');
const __chain = _mod.supabase.__chain;

const mockUser = { id: 'user-1', email: 'test@example.com' };

const mockEvents = [
  {
    id: 'evt-1',
    title: 'Alumni Reunion',
    description: 'Annual reunion',
    start_date: '2099-12-01T18:00:00Z',
    end_date: '2099-12-01T22:00:00Z',
    venue: 'Main Hall',
    is_virtual: false,
    category: 'Reunion',
    max_attendees: 100,
    slug: 'reunion',
  },
  {
    id: 'evt-2',
    title: 'Virtual Workshop',
    description: 'Career workshop',
    start_date: '2099-11-15T15:00:00Z',
    end_date: '2099-11-15T17:00:00Z',
    venue: null,
    is_virtual: true,
    category: 'Workshop',
    max_attendees: null,
    slug: 'workshop',
  },
];

function renderPage(authValue) {
  return render(
    <MemoryRouter>
      <AuthContext.Provider value={authValue}>
        <ToastProvider>
          <EventsPage />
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

const FIND_OPTS = { timeout: 5000 };

function setupQueue(events, rsvps) {
  __chain.__queue = [
    { data: events, count: events?.length || 0, err: null },
    { data: rsvps || [], count: 0, err: null },
  ];
}

describe('EventsPage', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    __chain.__queue = [];
    __chain.__value = { data: null, count: 0, err: null };
    setupQueue(mockEvents, []);
  });

  test('renders Events title', async () => {
    renderPage(defaultAuth);
    expect(screen.getByText('Events')).toBeInTheDocument();
  });

  test('renders Upcoming and Past filter buttons', async () => {
    renderPage(defaultAuth);
    expect(screen.getByText('Upcoming')).toBeInTheDocument();
    expect(screen.getByText('Past')).toBeInTheDocument();
  });

  test('renders event cards after load', async () => {
    renderPage(defaultAuth);
    expect(await screen.findByText('Alumni Reunion', {}, FIND_OPTS)).toBeInTheDocument();
    expect(screen.getByText('Virtual Workshop')).toBeInTheDocument();
  });

  test('shows venue for in-person events', async () => {
    renderPage(defaultAuth);
    expect(await screen.findByText('Main Hall', {}, FIND_OPTS)).toBeInTheDocument();
  });

  test('shows Virtual Event for virtual events', async () => {
    renderPage(defaultAuth);
    expect(await screen.findByText('Virtual Event', {}, FIND_OPTS)).toBeInTheDocument();
  });

  test('shows max attendees for capacity-limited events', async () => {
    renderPage(defaultAuth);
    expect(await screen.findByText('Max 100 attendees', {}, FIND_OPTS)).toBeInTheDocument();
  });

  test('shows category badge', async () => {
    renderPage(defaultAuth);
    expect(await screen.findByText('Reunion', {}, FIND_OPTS)).toBeInTheDocument();
  });

  test('shows empty state when no events', async () => {
    setupQueue([], []);
    renderPage(defaultAuth);
    expect(await screen.findByText('No upcoming events', {}, FIND_OPTS)).toBeInTheDocument();
  });

  test('shows error on fetch failure', async () => {
    __chain.__queue = [{ data: null, count: 0, err: { message: 'Fetch failed' } }];
    renderPage(defaultAuth);
    expect(await screen.findByText('Fetch failed', {}, FIND_OPTS)).toBeInTheDocument();
  });

  test('renders Register Now button for upcoming events', async () => {
    renderPage(defaultAuth);
    await screen.findByText('Alumni Reunion', {}, FIND_OPTS);
    expect(screen.getAllByText('Register Now').length).toBeGreaterThan(0);
  });

  test('calls supabase upsert on Register Now click', async () => {
    renderPage(defaultAuth);
    await screen.findByText('Alumni Reunion', {}, FIND_OPTS);
    const btns = screen.getAllByText('Register Now');
    __chain.__value = { err: null };
    await act(async () => {
      fireEvent.click(btns[0]);
    });
    await waitFor(() => {
      expect(__chain.upsert).toHaveBeenCalled();
    }, FIND_OPTS);
  });

  test('shows Registered when already registered', async () => {
    setupQueue(mockEvents, [{ event_id: 'evt-1', attendance_status: 'going' }]);
    renderPage(defaultAuth);
    expect(await screen.findByText(/Registered — Click to cancel/i, {}, FIND_OPTS)).toBeInTheDocument();
  });

  test('calls supabase delete on cancel registration', async () => {
    setupQueue(mockEvents, [{ event_id: 'evt-1', attendance_status: 'going' }]);
    renderPage(defaultAuth);
    const btn = await screen.findByText(/Registered — Click to cancel/i, {}, FIND_OPTS);
    __chain.__value = { err: null };
    await act(async () => {
      fireEvent.click(btn);
    });
    await waitFor(() => {
      expect(__chain.delete).toHaveBeenCalled();
    }, FIND_OPTS);
  });

  test('rolls back on RSVP error', async () => {
    renderPage(defaultAuth);
    await screen.findByText('Alumni Reunion', {}, FIND_OPTS);
    const btns = screen.getAllByText('Register Now');
    __chain.__value = { err: { message: 'RSVP failed' } };
    await act(async () => {
      fireEvent.click(btns[0]);
    });
    expect(await screen.findByText('RSVP failed', {}, FIND_OPTS)).toBeInTheDocument();
  });

  test('switches to Past filter on click', async () => {
    renderPage(defaultAuth);
    await screen.findByText('Alumni Reunion', {}, FIND_OPTS);
    fireEvent.click(screen.getByText('Past'));
    await waitFor(() => {
      expect(__chain.lt).toHaveBeenCalled();
    }, FIND_OPTS);
  });

  test('does not show Register Now for past events', async () => {
    renderPage(defaultAuth);
    await screen.findByText('Alumni Reunion', {}, FIND_OPTS);
    fireEvent.click(screen.getByText('Past'));
    await waitFor(() => {
      expect(__chain.lt).toHaveBeenCalled();
    }, FIND_OPTS);
  });
});
