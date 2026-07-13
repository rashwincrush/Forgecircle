import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import ActionRow from '../ActionRow';

jest.mock('react-router-dom', () => ({
  useNavigate: () => jest.fn(),
}));

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({ isFullyApproved: true, approvalStatus: 'approved' }),
}));

describe('ActionRow', () => {
  test('renders Connect button when no relationship', () => {
    render(<ActionRow meId="me" otherId="other" rel={null} onChanged={jest.fn()} />);
    expect(screen.getByTestId('connection-request-button')).toHaveTextContent('Connect');
  });

  test('renders Pending badge when sent pending', () => {
    render(
      <ActionRow meId="me" otherId="other" rel={{ status: 'pending', pending_side: 'sent' }} onChanged={jest.fn()} />
    );
    expect(screen.getByTestId('connection-pending-badge')).toHaveTextContent('Pending');
    expect(screen.getByTestId('connection-cancel-button')).toBeInTheDocument();
  });

  test('renders Accept/Decline when received pending', () => {
    render(
      <ActionRow meId="me" otherId="other" rel={{ status: 'pending', pending_side: 'received' }} onChanged={jest.fn()} />
    );
    expect(screen.getByTestId('connection-accept-button')).toHaveTextContent('Accept');
    expect(screen.getByTestId('connection-reject-button')).toHaveTextContent('Decline');
  });

  test('renders Message/Remove when connected', () => {
    render(
      <ActionRow meId="me" otherId="other" rel={{ status: 'accepted' }} onChanged={jest.fn()} />
    );
    expect(screen.getByTestId('connection-message-button')).toHaveTextContent('Message');
    expect(screen.getByTestId('connection-remove-button')).toHaveTextContent('Remove');
  });

  test('renders Share button', () => {
    render(<ActionRow meId="me" otherId="other" rel={null} onChanged={jest.fn()} />);
    expect(screen.getByTestId('connection-share-button')).toHaveTextContent('Share');
  });

  test('opens share modal when Share clicked', () => {
    render(<ActionRow meId="me" otherId="other" rel={null} onChanged={jest.fn()} />);
    fireEvent.click(screen.getByTestId('connection-share-button'));
    expect(screen.getByTestId('share-profile-modal')).toBeInTheDocument();
  });
});
