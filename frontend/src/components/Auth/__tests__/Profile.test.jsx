/**
 * @fileoverview Unit tests for Profile.js (main profile settings component)
 * Covers: rendering, edit mode toggle, form fields, analytics wiring
 * Personas: @QAEngineer + @SecurityAudit + @UIUXAudit + @SaaSArchitect
 */

import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import Profile from '../Profile';

const mockNavigate = jest.fn();
const mockUpdateProfile = jest.fn();
const mockGetUserRole = jest.fn();
const mockFetchUserProfile = jest.fn();
const mockRefetchAvatar = jest.fn();
const mockFrom = jest.fn();
const mockRpc = jest.fn();
const mockUpdate = jest.fn();

jest.mock('react-router-dom', () => ({
  useNavigate: () => mockNavigate,
}));

jest.mock('@tanstack/react-query', () => ({
  useQueryClient: () => ({ invalidateQueries: jest.fn() }),
}));

let mockRole = 'alumni';

const mockUser = {
  id: 'user-123',
  email: 'test@example.com',
};

const mockProfile = {
  id: 'user-123',
  email: 'test@example.com',
  first_name: 'John',
  last_name: 'Doe',
  headline: 'Software Engineer',
  location: 'New York',
  phone: '+14155552671',
  about: 'Experienced developer',
  company_name: 'TechCorp',
  current_job_title: 'Senior Engineer',
  experience: '10 years',
  degree_code: 'be',
  department_id: 'cse',
  graduation_year: 2015,
  student_id: 'S123',
  date_of_birth: '1990-01-01',
  skills: ['JavaScript', 'React'],
  achievements: [],
  interests: ['Reading'],
  languages: ['English'],
  industry: 'Technology',
  company_size: '51-200',
  company_website: 'https://techcorp.com',
  avatar_url: null,
  role: mockRole,
  is_approved: true,
  updated_at: '2024-01-01T00:00:00Z',
};

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({
    user: mockUser,
    profile: mockProfile,
    loading: false,
    updateProfile: mockUpdateProfile,
    getUserRole: () => mockRole,
    fetchUserProfile: mockFetchUserProfile,
  }),
}));

jest.mock('../../../hooks/useAvatar', () => ({
  useAvatar: () => ({ avatarUrl: null, refetch: mockRefetchAvatar }),
}));

jest.mock('../../../hooks/useAcademicsCatalog', () => ({
  useAcademicsCatalog: () => ({
    isValidDegree: () => true,
    isValidDepartmentFor: () => true,
    loading: false,
    degrees: [{ code: 'be', name: 'B.E.' }],
    getDepartments: () => [{ id: 'cse', name: 'Computer Science' }],
  }),
}));

jest.mock('../../../hooks/useProfileDegrees', () => ({
  useProfileDegrees: () => ({ additionalDegrees: [] }),
}));

jest.mock('../../../hooks/useProfileAchievements', () => ({
  useProfileAchievements: () => ({ achievements: [] }),
}));

jest.mock('../../../hooks/useFeatureFlag', () => ({
  useFeatureFlag: (flag) => flag === 'profile_genie_enabled',
}));

jest.mock('../../../services/avatar', () => ({
  __esModule: true,
  default: {
    deleteAvatar: jest.fn(() => Promise.resolve()),
    uploadAvatar: jest.fn(() => Promise.resolve()),
  },
}));

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    from: (...args) => mockFrom(...args),
    auth: {
      updateUser: jest.fn(() => Promise.resolve({ error: null })),
    },
    rpc: (...args) => mockRpc(...args),
  },
}));

jest.mock('../../../services/socialLinks.js', () => ({
  loadProfileSocialLinks: jest.fn(() => Promise.resolve({})),
  saveProfileSocialLinks: jest.fn(() => Promise.resolve()),
}));

jest.mock('../../../services/groqService', () => ({
  generateProfileCompletionSuggestions: jest.fn(() => Promise.resolve({ success: false })),
}));

jest.mock('../../../utils/profileAnalytics', () => ({
  profileAnalytics: {
    viewed: jest.fn(),
    editStarted: jest.fn(),
    editCancelled: jest.fn(),
    saved: jest.fn(),
    saveFailed: jest.fn(),
    avatarUploaded: jest.fn(),
    avatarDeleted: jest.fn(),
    publicPreviewViewed: jest.fn(),
  },
}));

jest.mock('qrcode.react', () => ({
  QRCodeSVG: () => <div data-testid="qrcode-mock">QR</div>,
}));

// Mock child components to isolate Profile.js testing
jest.mock('../ProfileResume', () => () => <div data-testid="profile-resume">Resume</div>);
jest.mock('../../Profile/AdditionalDegreesForm', () => () => <div data-testid="additional-degrees">Degrees</div>);
jest.mock('../../Profile/ProfessionalAchievementsForm', () => () => <div data-testid="professional-achievements">Achievements</div>);
jest.mock('../../academics/DegreeSelect', () => ({ value, onChange }) => (
  <select data-testid="degree-select" value={value} onChange={onChange}>
    <option value="be">B.E.</option>
  </select>
));
jest.mock('../../academics/DepartmentSelect', () => ({ value, onChange }) => (
  <select data-testid="department-select" value={value} onChange={onChange}>
    <option value="cse">Computer Science</option>
  </select>
));
jest.mock('../../common/Avatar', () => ({ src, alt }) => (
  <img data-testid="profile-avatar" src={src || '/default-avatar.svg'} alt={alt} />
));
jest.mock('../../Profile/ProfileViewToggle', () => () => <div data-testid="view-toggle">Toggle</div>);
jest.mock('../../Profile/PublicProfilePreview', () => () => <div data-testid="public-preview">Preview</div>);

describe('Profile.js', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockRole = 'alumni';
    mockGetUserRole.mockReturnValue('alumni');
    mockFrom.mockReturnValue({
      select: () => ({
        eq: () => ({
          neq: () => ({
            single: () => Promise.resolve({ data: mockProfile, error: null }),
            maybeSingle: () => Promise.resolve({ data: null, error: null }),
          }),
          single: () => Promise.resolve({ data: mockProfile, error: null }),
          maybeSingle: () => Promise.resolve({ data: null, error: null }),
        }),
        single: () => Promise.resolve({ data: mockProfile, error: null }),
        maybeSingle: () => Promise.resolve({ data: null, error: null }),
      }),
      update: (patch) => {
        mockUpdate(patch);
        return { eq: () => ({ select: () => ({ single: () => Promise.resolve({ data: { ...mockProfile, ...patch }, error: null }) }) }) };
      },
    });
    mockRpc.mockResolvedValue({ data: null, error: null });
    mockUpdateProfile.mockResolvedValue({
      id: 'user-123',
      first_name: 'John',
      last_name: 'Doe',
      current_job_title: 'Senior Engineer',
      company_name: 'TechCorp',
    });
    global.URL.createObjectURL = jest.fn(() => 'blob:mock-url');
  });

  afterEach(() => {
    delete global.URL.createObjectURL;
  });

  test('renders profile settings page with user info', async () => {
    render(<Profile />);
    await waitFor(() => {
      expect(screen.getByText('Profile Settings')).toBeInTheDocument();
    }, { timeout: 3000 });
    expect(screen.getByText('John Doe')).toBeInTheDocument();
    expect(screen.getByText('Software Engineer')).toBeInTheDocument();
    expect(screen.getByTestId('profile-avatar')).toBeInTheDocument();
  });

  test('toggles edit mode when Edit Profile is clicked', async () => {
    render(<Profile />);
    await screen.findByText('Profile Settings', { timeout: 3000 });

    const editBtn = screen.getByRole('button', { name: /edit profile/i });
    fireEvent.click(editBtn);

    await screen.findByDisplayValue('John', { timeout: 3000 });
    await screen.findByDisplayValue('Doe', { timeout: 3000 });
    await screen.findByDisplayValue('New York', { timeout: 3000 });
  });

  test('shows form fields in edit mode', async () => {
    render(<Profile />);
    await screen.findByText('Profile Settings', { timeout: 3000 });

    fireEvent.click(screen.getByRole('button', { name: /edit profile/i }));

    await screen.findByDisplayValue('John', { timeout: 3000 });
    await screen.findByDisplayValue('Doe', { timeout: 3000 });
    await screen.findByDisplayValue('New York', { timeout: 3000 });
    await screen.findByDisplayValue('Senior Engineer', { timeout: 3000 });
    await screen.findByDisplayValue('TechCorp', { timeout: 3000 });
  });

  test('cancel button appears in edit mode', async () => {
    render(<Profile />);
    await screen.findByText('Profile Settings', { timeout: 3000 });

    fireEvent.click(screen.getByRole('button', { name: /edit profile/i }));
    await screen.findByDisplayValue('John', { timeout: 3000 });

    expect(screen.getByRole('button', { name: /cancel editing/i })).toBeInTheDocument();
  });

  test('student profile shows student ID field', async () => {
    mockRole = 'student';
    mockGetUserRole.mockReturnValue('student');
    render(<Profile />);
    await screen.findByText('Profile Settings', { timeout: 3000 });

    fireEvent.click(screen.getByRole('button', { name: /edit profile/i }));
    await screen.findByDisplayValue('John', { timeout: 3000 });

    expect(screen.getByDisplayValue('S123')).toBeInTheDocument();
  });

  test('employer profile skips degree and department fields', async () => {
    mockRole = 'employer';
    mockGetUserRole.mockReturnValue('employer');
    render(<Profile />);
    await screen.findByText('Profile Settings', { timeout: 3000 });

    fireEvent.click(screen.getByRole('button', { name: /edit profile/i }));
    await screen.findByDisplayValue('John', { timeout: 3000 });

    expect(screen.queryByTestId('degree-select')).not.toBeInTheDocument();
    expect(screen.queryByTestId('department-select')).not.toBeInTheDocument();
  });

  test('avatar upload rejects invalid file type', async () => {
    render(<Profile />);
    await screen.findByText('Profile Settings', { timeout: 3000 });

    fireEvent.click(screen.getByRole('button', { name: /edit profile/i }));
    await screen.findByDisplayValue('John', { timeout: 3000 });

    const fileInput = screen.getByLabelText('Change profile photo');

    const invalidFile = new File(['invalid'], 'test.txt', { type: 'text/plain' });
    fireEvent.change(fileInput, { target: { files: [invalidFile] } });

    expect(screen.getByTestId('profile-avatar')).toHaveAttribute('src', '/default-avatar.svg');
  });

  test('avatar upload rejects oversized files', async () => {
    render(<Profile />);
    await screen.findByText('Profile Settings', { timeout: 3000 });

    fireEvent.click(screen.getByRole('button', { name: /edit profile/i }));
    await screen.findByDisplayValue('John', { timeout: 3000 });

    const fileInput = screen.getByLabelText('Change profile photo');

    const oversizedFile = new File(['x'.repeat(3 * 1024 * 1024)], 'large.jpg', { type: 'image/jpeg' });
    fireEvent.change(fileInput, { target: { files: [oversizedFile] } });

    expect(screen.getByTestId('profile-avatar')).toHaveAttribute('src', '/default-avatar.svg');
  });

  test('valid avatar file selection sets local preview', async () => {
    render(<Profile />);
    await screen.findByText('Profile Settings', { timeout: 3000 });

    fireEvent.click(screen.getByRole('button', { name: /edit profile/i }));
    await screen.findByDisplayValue('John', { timeout: 3000 });

    const fileInput = screen.getByLabelText('Change profile photo');

    const validFile = new File(['valid'], 'avatar.jpg', { type: 'image/jpeg' });
    fireEvent.change(fileInput, { target: { files: [validFile] } });

    await waitFor(() => {
      expect(screen.getByTestId('profile-avatar')).toBeInTheDocument();
    }, { timeout: 3000 });
  });

  test('AI suggestion button exists in edit mode', async () => {
    render(<Profile />);
    await screen.findByText('Profile Settings', { timeout: 3000 });

    fireEvent.click(screen.getByRole('button', { name: /edit profile/i }));
    await screen.findByDisplayValue('John', { timeout: 3000 });

    expect(screen.getByText(/AI Complete Profile/i)).toBeInTheDocument();
  });

  test('AI suggestion generation triggers service call on click', async () => {
    const { generateProfileCompletionSuggestions } = jest.requireMock('../../../services/groqService');
    generateProfileCompletionSuggestions.mockResolvedValue({ success: false });

    render(<Profile />);
    await screen.findByText('Profile Settings', { timeout: 3000 });

    fireEvent.click(screen.getByRole('button', { name: /edit profile/i }));
    await screen.findByDisplayValue('John', { timeout: 3000 });

    const aiBtn = screen.getByText(/AI Complete Profile/i);
    fireEvent.click(aiBtn);

    await waitFor(() => {
      expect(generateProfileCompletionSuggestions).toHaveBeenCalled();
    }, { timeout: 3000 });
  });

  test('profile save strips privileged admin-only fields before database update', async () => {
    render(<Profile />);
    await screen.findByText('Profile Settings', { timeout: 3000 });

    fireEvent.click(screen.getByRole('button', { name: /edit profile/i }));
    await screen.findByDisplayValue('John', { timeout: 3000 });

    const saveBtn = screen.getByRole('button', { name: /save changes/i });
    fireEvent.click(saveBtn);

    await waitFor(() => {
      expect(mockUpdate).toHaveBeenCalled();
    }, { timeout: 3000 });

    const updatePayload = mockUpdate.mock.calls[0][0];
    expect(updatePayload).toEqual(expect.any(Object));
    expect(updatePayload).not.toHaveProperty('role');
    expect(updatePayload).not.toHaveProperty('plan');
    expect(updatePayload).not.toHaveProperty('approval_status');
    expect(updatePayload).not.toHaveProperty('is_admin');
    expect(updatePayload).not.toHaveProperty('is_approved');
    // Legitimate fields should still be present
    expect(updatePayload).toHaveProperty('first_name', 'John');
    expect(updatePayload).toHaveProperty('last_name', 'Doe');
  });
});
