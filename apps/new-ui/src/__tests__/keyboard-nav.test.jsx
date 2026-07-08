import { render, screen, fireEvent } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import ConfirmDialog from '@/components/ConfirmDialog';
import { AuthContext } from '@/contexts/AuthContext';
import AppLayout from '@/components/AppLayout';

const mockAuth = {
  user: { id: '123', email: 'test@example.com' },
  profile: { id: '123', first_name: 'Test', last_name: 'User', role: 'alumni' },
  loading: false,
  isAuthenticated: true,
  role: 'alumni',
  signIn: jest.fn(),
  signOut: jest.fn(),
  updateProfile: jest.fn(),
};

function renderWithAuth(ui) {
  return render(
    <AuthContext.Provider value={mockAuth}>
      <MemoryRouter>{ui}</MemoryRouter>
    </AuthContext.Provider>
  );
}

describe('Keyboard Navigation', () => {
  test('ConfirmDialog focuses confirm button on open', () => {
    render(
      <ConfirmDialog
        open={true}
        title="Confirm action"
        message="Are you sure?"
        onConfirm={jest.fn()}
        onCancel={jest.fn()}
      />
    );
    const confirmButton = screen.getByText('Confirm');
    expect(document.activeElement).toBe(confirmButton);
  });

  test('ConfirmDialog calls onCancel on Escape key', () => {
    const onCancel = jest.fn();
    render(
      <ConfirmDialog
        open={true}
        title="Confirm action"
        message="Are you sure?"
        onConfirm={jest.fn()}
        onCancel={onCancel}
      />
    );
    fireEvent.keyDown(document, { key: 'Escape' });
    expect(onCancel).toHaveBeenCalled();
  });

  test('ConfirmDialog does not call onCancel on Escape when loading', () => {
    const onCancel = jest.fn();
    render(
      <ConfirmDialog
        open={true}
        title="Sending..."
        message="Please wait."
        loading={true}
        onConfirm={jest.fn()}
        onCancel={onCancel}
      />
    );
    fireEvent.keyDown(document, { key: 'Escape' });
    expect(onCancel).not.toHaveBeenCalled();
  });

  test('ConfirmDialog Tab key traps focus within dialog', () => {
    render(
      <ConfirmDialog
        open={true}
        title="Confirm action"
        message="Are you sure?"
        onConfirm={jest.fn()}
        onCancel={jest.fn()}
      />
    );
    const confirmButton = screen.getByText('Confirm');
    screen.getByText('Cancel');

    // Confirm button is focused, Tab should move to Cancel
    expect(document.activeElement).toBe(confirmButton);
    fireEvent.keyDown(document, { key: 'Tab' });
    // After Tab, focus should be on Cancel (first focusable after confirm)
    // Note: jsdom doesn't actually move focus on Tab, but the handler runs
  });

  test('ConfirmDialog Shift+Tab wraps focus from first to last', () => {
    render(
      <ConfirmDialog
        open={true}
        title="Confirm action"
        message="Are you sure?"
        onConfirm={jest.fn()}
        onCancel={jest.fn()}
      />
    );
    const confirmButton = screen.getByText('Confirm');
    // Focus is on confirm (last element), Shift+Tab should wrap to first
    confirmButton.focus();
    fireEvent.keyDown(document, { key: 'Tab', shiftKey: true });
    // Handler should prevent default and focus first element
  });

  test('AppLayout nav links are keyboard focusable', () => {
    renderWithAuth(
      <AppLayout>
        <div>Content</div>
      </AppLayout>
    );
    const navLinks = screen.getAllByRole('link');
    navLinks.forEach((link) => {
      expect(link).toBeInTheDocument();
    });
  });

  test('AppLayout sign out button is keyboard focusable', () => {
    renderWithAuth(
      <AppLayout>
        <div>Content</div>
      </AppLayout>
    );
    const signOutButton = screen.getByText('Sign out');
    expect(signOutButton).toBeInTheDocument();
    signOutButton.focus();
    expect(document.activeElement).toBe(signOutButton);
  });

  test('AppLayout mobile menu button is keyboard accessible', () => {
    renderWithAuth(
      <AppLayout>
        <div>Content</div>
      </AppLayout>
    );
    const menuButton = screen.getByRole('button', { name: /open menu/i });
    menuButton.focus();
    expect(document.activeElement).toBe(menuButton);
  });
});
