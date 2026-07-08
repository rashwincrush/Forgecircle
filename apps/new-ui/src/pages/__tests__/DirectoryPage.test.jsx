import { render, screen, fireEvent, act } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import DirectoryPage from '@/pages/DirectoryPage';

jest.mock('@/lib/supabase', () => {
  const chain = {
    __value: { data: null, count: 0, err: null },
    select: jest.fn().mockReturnThis(),
    order: jest.fn().mockReturnThis(),
    range: jest.fn().mockReturnThis(),
    eq: jest.fn().mockReturnThis(),
    ilike: jest.fn().mockReturnThis(),
    or: jest.fn().mockReturnThis(),
    limit: jest.fn().mockReturnThis(),
    then: jest.fn(function (resolve) { resolve(chain.__value); }),
  };
  return {
    supabase: { from: jest.fn(() => chain), __chain: chain },
  };
});

const _mod = require('@/lib/supabase');
const __chain = _mod.supabase.__chain;

function renderPage() {
  return render(
    <MemoryRouter>
      <DirectoryPage />
    </MemoryRouter>
  );
}

const mockProfiles = [
  {
    id: '1',
    first_name: 'Jane',
    last_name: 'Doe',
    full_name: 'Jane Doe',
    avatar_url: null,
    graduation_year: 2020,
    current_company: 'Acme',
    current_position: 'Engineer',
    location: 'NYC',
    is_mentor: false,
  },
  {
    id: '2',
    first_name: 'John',
    last_name: 'Smith',
    full_name: 'John Smith',
    avatar_url: 'https://example.com/avatar.jpg',
    graduation_year: 2019,
    current_company: 'Tech Corp',
    current_position: 'Manager',
    location: 'SF',
    is_mentor: true,
  },
];

async function flushDebounce() {
  await act(async () => {
    jest.advanceTimersByTime(400);
  });
}

describe('DirectoryPage', () => {
  beforeEach(() => {
    jest.useFakeTimers('legacy');
    jest.clearAllMocks();
    __chain.__value = { data: mockProfiles, count: 2, err: null };
  });

  afterEach(() => {
    jest.useRealTimers();
  });

  test('renders Alumni Directory title', () => {
    renderPage();
    expect(screen.getByText('Alumni Directory')).toBeInTheDocument();
  });

  test('renders search input', () => {
    renderPage();
    expect(screen.getByPlaceholderText('Search by name...')).toBeInTheDocument();
  });

  test('renders graduation year filter', () => {
    renderPage();
    expect(screen.getByPlaceholderText('Graduation year')).toBeInTheDocument();
  });

  test('renders company filter', () => {
    renderPage();
    expect(screen.getByPlaceholderText('Company')).toBeInTheDocument();
  });

  test('shows loading skeletons initially', () => {
    renderPage();
    expect(document.querySelector('.animate-pulse')).toBeInTheDocument();
  });

  test('renders profile cards after load', async () => {
    renderPage();
    await flushDebounce();
    expect(screen.getByText('Jane Doe')).toBeInTheDocument();
    expect(screen.getByText('John Smith')).toBeInTheDocument();
  });

  test('shows mentor badge for mentors', async () => {
    renderPage();
    await flushDebounce();
    expect(screen.getByText('Mentor')).toBeInTheDocument();
  });

  test('shows graduation year', async () => {
    renderPage();
    await flushDebounce();
    expect(screen.getByText('Class of 2020')).toBeInTheDocument();
    expect(screen.getByText('Class of 2019')).toBeInTheDocument();
  });

  test('shows result count', async () => {
    renderPage();
    await flushDebounce();
    expect(screen.getByText(/2 alumni found/i)).toBeInTheDocument();
  });

  test('shows empty state when no results', async () => {
    __chain.__value = { data: [], count: 0, err: null };
    renderPage();
    await flushDebounce();
    expect(screen.getByText('No alumni found')).toBeInTheDocument();
  });

  test('shows error on fetch failure', async () => {
    __chain.__value = { data: null, count: 0, err: { message: 'DB error' } };
    renderPage();
    await flushDebounce();
    expect(screen.getByText('DB error')).toBeInTheDocument();
  });

  test('updates search input on type', () => {
    renderPage();
    const searchInput = screen.getByPlaceholderText('Search by name...');
    fireEvent.change(searchInput, { target: { value: 'Jane' } });
    expect(searchInput.value).toBe('Jane');
  });

  test('updates year filter on type', () => {
    renderPage();
    const yearInput = screen.getByPlaceholderText('Graduation year');
    fireEvent.change(yearInput, { target: { value: '2020' } });
    expect(yearInput.value).toBe('2020');
  });

  test('updates company filter on type', () => {
    renderPage();
    const companyInput = screen.getByPlaceholderText('Company');
    fireEvent.change(companyInput, { target: { value: 'Acme' } });
    expect(companyInput.value).toBe('Acme');
  });

  test('renders avatar image when avatar_url present', async () => {
    renderPage();
    await flushDebounce();
    const img = document.querySelector('img[src="https://example.com/avatar.jpg"]');
    expect(img).toBeInTheDocument();
  });

  test('renders initial fallback when no avatar_url', async () => {
    renderPage();
    await flushDebounce();
    expect(screen.getByText('J')).toBeInTheDocument();
  });

  // Pagination tests
  test('shows pagination when totalPages > 1', async () => {
    // 25 profiles = 2 pages (PAGE_SIZE=20)
    const manyProfiles = Array.from({ length: 25 }, (_, i) => ({
      id: String(i),
      first_name: `User${i}`,
      last_name: 'Test',
      full_name: `User${i} Test`,
      avatar_url: null,
      graduation_year: 2020,
      is_mentor: false,
    }));
    __chain.__value = { data: manyProfiles.slice(0, 20), count: 25, err: null };
    renderPage();
    await flushDebounce();
    expect(screen.getByText(/Page 1 of 2/i)).toBeInTheDocument();
  });

  test('shows Prev button disabled on page 0', async () => {
    const manyProfiles = Array.from({ length: 25 }, (_, i) => ({
      id: String(i),
      first_name: `User${i}`,
      last_name: 'Test',
      full_name: `User${i} Test`,
      avatar_url: null,
      graduation_year: 2020,
      is_mentor: false,
    }));
    __chain.__value = { data: manyProfiles.slice(0, 20), count: 25, err: null };
    renderPage();
    await flushDebounce();
    const prevButton = screen.getByText('Prev').closest('button');
    expect(prevButton).toBeDisabled();
  });

  test('shows Next button enabled when hasNext', async () => {
    const manyProfiles = Array.from({ length: 25 }, (_, i) => ({
      id: String(i),
      first_name: `User${i}`,
      last_name: 'Test',
      full_name: `User${i} Test`,
      avatar_url: null,
      graduation_year: 2020,
      is_mentor: false,
    }));
    __chain.__value = { data: manyProfiles.slice(0, 20), count: 25, err: null };
    renderPage();
    await flushDebounce();
    const nextButton = screen.getByText('Next').closest('button');
    expect(nextButton).not.toBeDisabled();
  });

  test('does not show pagination when only 1 page', async () => {
    renderPage();
    await flushDebounce();
    expect(screen.queryByText('Prev')).not.toBeInTheDocument();
    expect(screen.queryByText('Next')).not.toBeInTheDocument();
  });

  test('caps totalPages at 500', async () => {
    // 10001 profiles would be 500.05 pages, capped at 500
    __chain.__value = { data: mockProfiles, count: 10001, err: null };
    renderPage();
    await flushDebounce();
    expect(screen.getByText(/Page 1 of 500/i)).toBeInTheDocument();
  });
});
