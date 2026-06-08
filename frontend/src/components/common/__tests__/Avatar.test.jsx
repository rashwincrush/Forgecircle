/**
 * Avatar Component Tests
 * Tests for the Avatar component with proper React 18 testing patterns
 */

import React from 'react';
import { render, screen, waitFor, fireEvent, act } from '@testing-library/react';
import '@testing-library/jest-dom';

// Mock logger
jest.mock('../../../utils/logger', () => ({
  __esModule: true,
  default: {
    debug: jest.fn(),
    info: jest.fn(),
    log: jest.fn(),
    warn: jest.fn(),
    error: jest.fn(),
  },
}));

// Mock window.matchMedia
Object.defineProperty(window, 'matchMedia', {
  writable: true,
  value: jest.fn().mockImplementation(query => ({
    matches: false,
    media: query,
    onchange: null,
    addListener: jest.fn(),
    removeListener: jest.fn(),
    addEventListener: jest.fn(),
    removeEventListener: jest.fn(),
    dispatchEvent: jest.fn(),
  })),
});

// Import Avatar after mocks
import Avatar from '../Avatar';

describe('Avatar Component', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe('Initials Fallback', () => {
    it('renders initials fallback when no src provided', () => {
      render(<Avatar alt="Ashwin Kumar" />);
      expect(screen.getByText('AK')).toBeInTheDocument();
    });

    it('renders initials from single name', () => {
      render(<Avatar alt="Ashwin" />);
      expect(screen.getByText('AS')).toBeInTheDocument();
    });

    it('handles empty alt text gracefully', () => {
      render(<Avatar alt="" />);
      expect(screen.getByText('?')).toBeInTheDocument();
    });

    it('handles null/undefined alt', () => {
      render(<Avatar />);
      expect(screen.getByText('?')).toBeInTheDocument();
    });
  });

  describe('Image Rendering', () => {
    it('renders image when src is provided', async () => {
      const { container } = render(<Avatar src="https://example.com/avatar.jpg" alt="Ashwin Kumar" />);

      const img = container.querySelector('img');
      expect(img).toBeInTheDocument();
      expect(img).toHaveAttribute('src', 'https://example.com/avatar.jpg');
      expect(img).toHaveAttribute('loading', 'lazy');
    });

    it('falls back to initials on image error', async () => {
      const { container } = render(<Avatar src="https://example.com/broken.jpg" alt="Ashwin Kumar" />);

      const img = container.querySelector('img');

      // Simulate image error
      await act(async () => {
        fireEvent.error(img);
      });

      await waitFor(() => {
        expect(screen.getByText('AK')).toBeInTheDocument();
      });
    });

    it('applies cache-buster to image URL', () => {
      const { container } = render(<Avatar src="https://example.com/avatar.jpg" alt="Test" version="123" />);

      const img = container.querySelector('img');
      expect(img.src).toContain('v=123');
    });

    it('uses eager loading when specified', () => {
      const { container } = render(<Avatar src="https://example.com/avatar.jpg" alt="Test" loading="eager" />);

      const img = container.querySelector('img');
      expect(img).toHaveAttribute('loading', 'eager');
    });
  });

  describe('Styling', () => {
    it('renders with correct size classes', () => {
      const { container } = render(<Avatar alt="Test User" size={64} />);
      expect(container.querySelector('.w-16')).toBeInTheDocument();
      expect(container.querySelector('.h-16')).toBeInTheDocument();
    });

    it('renders square shape for company logos', () => {
      const { container } = render(<Avatar alt="ForgeAsh" square />);
      expect(container.querySelector('.rounded-md')).toBeInTheDocument();
    });

    it('applies custom className', () => {
      const { container } = render(<Avatar alt="Test" className="custom-class" />);
      expect(container.firstChild).toHaveClass('custom-class');
    });
  });

  describe('Role Badge', () => {
    it('renders role badge when provided', () => {
      const { container } = render(<Avatar alt="Test User" badge="student" />);
      const badge = container.querySelector('[aria-label="student badge"]');
      expect(badge).toBeInTheDocument();
    });

    it('does not render badge when not provided', () => {
      const { container } = render(<Avatar alt="Test User" />);
      const badge = container.querySelector('[aria-label*="badge"]');
      expect(badge).not.toBeInTheDocument();
    });
  });

  describe('Accessibility', () => {
    it('has proper accessibility attributes', () => {
      const { container } = render(<Avatar alt="Ashwin Kumar" />);

      const avatarContainer = container.firstChild;
      expect(avatarContainer).toHaveAttribute('role', 'img');
      expect(avatarContainer).toHaveAttribute('aria-label', 'Ashwin Kumar');
    });

    it('shows initials with proper aria-label when image fails', async () => {
      const { container } = render(<Avatar src="broken.jpg" alt="Ashwin Kumar" />);

      const img = container.querySelector('img');
      await act(async () => {
        fireEvent.error(img);
      });

      await waitFor(() => {
        const initialsDiv = container.querySelector('[data-testid="avatar-initials"]');
        expect(initialsDiv).toBeInTheDocument();
        expect(initialsDiv).toHaveAttribute('aria-label', 'Ashwin Kumar (initials)');
        expect(initialsDiv).toHaveTextContent('AK');
      });
    });
  });

  describe('Loading State', () => {
    it('shows skeleton while image loads', () => {
      const { container } = render(<Avatar src="https://example.com/avatar.jpg" alt="Test" />);
      const skeleton = container.querySelector('[data-testid="avatar-skeleton"]');
      expect(skeleton).toBeInTheDocument();
    });

    it('does not show skeleton for eager loading', () => {
      const { container } = render(<Avatar src="https://example.com/avatar.jpg" alt="Test" loading="eager" />);
      const skeleton = container.querySelector('[data-testid="avatar-skeleton"]');
      expect(skeleton).not.toBeInTheDocument();
    });

    it('hides skeleton after image loads', async () => {
      const { container } = render(<Avatar src="https://example.com/avatar.jpg" alt="Test" />);

      const img = container.querySelector('img');
      await act(async () => {
        fireEvent.load(img);
      });

      await waitFor(() => {
        const skeleton = container.querySelector('[data-testid="avatar-skeleton"]');
        expect(skeleton).not.toBeInTheDocument();
      });
    });
  });
});
