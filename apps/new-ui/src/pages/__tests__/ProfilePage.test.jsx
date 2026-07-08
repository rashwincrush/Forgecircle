import { render, screen, fireEvent, waitFor, act } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { AuthContext } from '@/contexts/AuthContext';
import { ToastProvider } from '@/components/Toast';
import ProfilePage from '@/pages/ProfilePage';

jest.mock('@/lib/supabase', () => {
  const chain = {
    __value: { data: null, count: 0, err: null },
    select: jest.fn().mockReturnThis(),
    eq: jest.fn().mockReturnThis(),
    update: jest.fn().mockReturnThis(),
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

const mockUser = { id: 'user-1', email: 'jane@example.com' };

const mockProfile = {
  id: 'user-1',
  first_name: 'Jane',
  last_name: 'Doe',
  full_name: 'Jane Doe',
  bio: 'Software engineer',
  current_company: 'Acme',
  current_position: 'Engineer',
  location: 'NYC',
  linkedin_url: 'https://linkedin.com/in/jane',
  website_url: 'https://jane.com',
  graduation_year: 2020,
  avatar_url: null,
};

function renderPage(authValue) {
  return render(
    <MemoryRouter>
      <AuthContext.Provider value={authValue}>
        <ToastProvider>
          <ProfilePage />
        </ToastProvider>
      </AuthContext.Provider>
    </MemoryRouter>
  );
}

const defaultAuth = {
  user: mockUser,
  profile: mockProfile,
  loading: false,
  isAuthenticated: true,
  role: 'alumni',
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

describe('ProfilePage', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    __chain.__value = { err: null };
  });

  test('renders My Profile title', () => {
    renderPage(defaultAuth);
    expect(screen.getByText('My Profile')).toBeInTheDocument();
  });

  test('renders Edit Profile button', () => {
    renderPage(defaultAuth);
    expect(screen.getByText('Edit Profile')).toBeInTheDocument();
  });

  test('shows profile name in header', () => {
    renderPage(defaultAuth);
    expect(screen.getByText('Jane Doe')).toBeInTheDocument();
  });

  test('shows email in header', () => {
    renderPage(defaultAuth);
    expect(screen.getByText('jane@example.com')).toBeInTheDocument();
  });

  test('shows graduation year', () => {
    renderPage(defaultAuth);
    expect(screen.getByText('Class of 2020')).toBeInTheDocument();
  });

  test('shows initial fallback when no avatar', () => {
    renderPage(defaultAuth);
    expect(screen.getByText('J')).toBeInTheDocument();
  });

  test('enters edit mode on Edit Profile click', () => {
    renderPage(defaultAuth);
    fireEvent.click(screen.getByText('Edit Profile'));
    expect(screen.getByText('Save')).toBeInTheDocument();
    expect(screen.getByText('Cancel')).toBeInTheDocument();
  });

  test('exits edit mode on Cancel click', () => {
    renderPage(defaultAuth);
    fireEvent.click(screen.getByText('Edit Profile'));
    expect(screen.getByText('Save')).toBeInTheDocument();
    fireEvent.click(screen.getByText('Cancel'));
    expect(screen.queryByText('Save')).not.toBeInTheDocument();
  });

  test('renders First Name field', () => {
    renderPage(defaultAuth);
    expect(screen.getByText('First Name')).toBeInTheDocument();
  });

  test('renders Last Name field', () => {
    renderPage(defaultAuth);
    expect(screen.getByText('Last Name')).toBeInTheDocument();
  });

  test('renders Location field', () => {
    renderPage(defaultAuth);
    expect(screen.getByText('Location')).toBeInTheDocument();
  });

  test('renders Bio field', () => {
    renderPage(defaultAuth);
    expect(screen.getByText('Bio')).toBeInTheDocument();
  });

  test('shows loading spinner when no profile', () => {
    renderPage({ ...defaultAuth, profile: null });
    expect(document.querySelector('.animate-spin')).toBeInTheDocument();
  });

  test('calls supabase update on save', async () => {
    renderPage(defaultAuth);
    fireEvent.click(screen.getByText('Edit Profile'));
    await act(async () => {
      fireEvent.click(screen.getByText('Save'));
    });
    await waitFor(() => {
      expect(__chain.eq).toHaveBeenCalled();
    });
  });

  test('shows error for first name too long', async () => {
    renderPage(defaultAuth);
    fireEvent.click(screen.getByText('Edit Profile'));
    const firstNameInput = screen.getByDisplayValue('Jane');
    fireEvent.change(firstNameInput, {
      target: { value: 'A'.repeat(101), name: 'first_name' },
    });
    await act(async () => {
      fireEvent.click(screen.getByText('Save'));
    });
    expect(screen.getByText('First name must be under 100 characters.')).toBeInTheDocument();
  });

  test('shows error for last name too long', async () => {
    renderPage(defaultAuth);
    fireEvent.click(screen.getByText('Edit Profile'));
    const lastNameInput = screen.getByDisplayValue('Doe');
    fireEvent.change(lastNameInput, {
      target: { value: 'B'.repeat(101), name: 'last_name' },
    });
    await act(async () => {
      fireEvent.click(screen.getByText('Save'));
    });
    expect(screen.getByText('Last name must be under 100 characters.')).toBeInTheDocument();
  });

  test('shows error for invalid LinkedIn URL (non-linkedin domain)', async () => {
    renderPage(defaultAuth);
    fireEvent.click(screen.getByText('Edit Profile'));
    const linkedinInput = screen.getByDisplayValue('https://linkedin.com/in/jane');
    fireEvent.change(linkedinInput, {
      target: { value: 'https://github.com/jane', name: 'linkedin_url' },
    });
    await act(async () => {
      fireEvent.click(screen.getByText('Save'));
    });
    expect(screen.getByText(/LinkedIn URL must be a linkedin.com domain/i)).toBeInTheDocument();
  });

  test('shows error for non-http URL', async () => {
    renderPage(defaultAuth);
    fireEvent.click(screen.getByText('Edit Profile'));
    const websiteInput = screen.getByDisplayValue('https://jane.com');
    fireEvent.change(websiteInput, {
      target: { value: 'ftp://jane.com', name: 'website_url' },
    });
    await act(async () => {
      fireEvent.click(screen.getByText('Save'));
    });
    expect(screen.getByText(/must be http or https/i)).toBeInTheDocument();
  });

  test('rolls back on save error', async () => {
    __chain.__value = { err: { message: 'Update failed' } };
    renderPage(defaultAuth);
    fireEvent.click(screen.getByText('Edit Profile'));
    await act(async () => {
      fireEvent.click(screen.getByText('Save'));
    });
    await waitFor(() => {
      expect(screen.getByText('Update failed')).toBeInTheDocument();
    });
  });

  test('shows success message after successful save', async () => {
    renderPage(defaultAuth);
    fireEvent.click(screen.getByText('Edit Profile'));
    await act(async () => {
      fireEvent.click(screen.getByText('Save'));
    });
    await waitFor(() => {
      expect(screen.getAllByText('Profile updated successfully!').length).toBeGreaterThan(0);
    });
  });
});
