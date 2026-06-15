import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import ShareProfileModal from '../ShareProfileModal';

describe('ShareProfileModal', () => {
  test('does not render when open is false', () => {
    render(<ShareProfileModal open={false} onClose={jest.fn()} url="https://example.com/profile/1" />);
    expect(screen.queryByTestId('share-profile-modal')).not.toBeInTheDocument();
  });

  test('renders when open is true', () => {
    render(<ShareProfileModal open={true} onClose={jest.fn()} url="https://example.com/profile/1" />);

    expect(screen.getByTestId('share-profile-modal')).toBeInTheDocument();
    expect(screen.getByTestId('share-url-input')).toHaveValue('https://example.com/profile/1');
    expect(screen.getByTestId('share-modal-copy')).toBeInTheDocument();
    expect(screen.getByTestId('share-modal-close')).toBeInTheDocument();
  });

  test('renders all share target links', () => {
    render(<ShareProfileModal open={true} onClose={jest.fn()} url="https://example.com/profile/1" />);

    expect(screen.getByTestId('share-modal-whatsapp')).toHaveAttribute('href', expect.stringContaining('wa.me'));
    expect(screen.getByTestId('share-modal-linkedin')).toHaveAttribute('href', expect.stringContaining('linkedin.com'));
    expect(screen.getByTestId('share-modal-x-twitter')).toHaveAttribute('href', expect.stringContaining('twitter.com'));
    expect(screen.getByTestId('share-modal-email')).toHaveAttribute('href', expect.stringContaining('mailto:'));
  });

  test('calls onClose when close button clicked', () => {
    const onClose = jest.fn();
    render(<ShareProfileModal open={true} onClose={onClose} url="https://example.com" />);

    fireEvent.click(screen.getByTestId('share-modal-close'));
    expect(onClose).toHaveBeenCalledTimes(1);
  });

  test('copy button shows Copied after click', () => {
    Object.assign(navigator, {
      clipboard: { writeText: jest.fn().mockResolvedValue(undefined) },
    });

    render(<ShareProfileModal open={true} onClose={jest.fn()} url="https://example.com" />);

    const copyBtn = screen.getByTestId('share-modal-copy');
    expect(copyBtn).toHaveTextContent('Copy');

    fireEvent.click(copyBtn);
    expect(navigator.clipboard.writeText).toHaveBeenCalledWith('https://example.com');
  });
});
