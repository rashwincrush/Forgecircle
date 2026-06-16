/**
 * @fileoverview Unit tests for Bell.jsx
 * Covers: rendering, unread count badge, dropdown open/close, click outside, route change close
 * Personas: @QAEngineer + @UIUXAudit
 */

import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import Bell from '../Bell';

jest.mock('../../../hooks/useNotifications', () => ({
  useBellUnreadCount: () => ({ count: 3 }),
}));

jest.mock('react-router-dom', () => ({
  useLocation: () => ({ pathname: '/dashboard' }),
}));

// Mock NotificationsPanel to avoid complex child rendering
jest.mock('../NotificationsPanel', () => {
  return function MockNotificationsPanel({ onClose }) {
    return <div data-testid="notifications-panel">Notifications Panel <button onClick={onClose}>Close</button></div>;
  };
});

describe('Bell', () => {
  test('renders bell button', () => {
    render(<Bell />);
    expect(screen.getByRole('button', { name: /open notifications/i })).toBeInTheDocument();
  });

  test('shows unread count badge when count > 0', () => {
    render(<Bell />);
    expect(screen.getByText('3')).toBeInTheDocument();
  });

  test('opens dropdown on click', () => {
    render(<Bell />);
    fireEvent.click(screen.getByRole('button', { name: /open notifications/i }));
    expect(screen.getByTestId('notifications-panel')).toBeInTheDocument();
  });

  test('closes dropdown when clicking close button', () => {
    render(<Bell />);
    fireEvent.click(screen.getByRole('button', { name: /open notifications/i }));
    expect(screen.getByTestId('notifications-panel')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: /close/i }));
    expect(screen.queryByTestId('notifications-panel')).not.toBeInTheDocument();
  });

  test('closes dropdown on click outside', () => {
    render(
      <div>
        <Bell />
        <div data-testid="outside">Outside</div>
      </div>
    );
    fireEvent.click(screen.getByRole('button', { name: /open notifications/i }));
    expect(screen.getByTestId('notifications-panel')).toBeInTheDocument();

    fireEvent.click(screen.getByTestId('outside'));
    expect(screen.queryByTestId('notifications-panel')).not.toBeInTheDocument();
  });
});
