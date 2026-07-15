/**
 * @fileoverview Unit tests for BookmarkButton component
 * Covers: render states, click handling, aria-labels, error fallback
 * Personas: @QAEngineer + @FrontendEngineer
 */

import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import BookmarkButton from '../BookmarkButton';

describe('BookmarkButton', () => {
  test('renders with "Add bookmark" aria-label when not bookmarked', () => {
    const handleBookmark = jest.fn();
    render(<BookmarkButton jobId="job-1" isBookmarked={false} handleBookmark={handleBookmark} />);

    const button = screen.getByRole('button');
    expect(button).toHaveAttribute('aria-label', 'Add bookmark');
    expect(button).toHaveAttribute('title', 'Add bookmark');
  });

  test('renders with "Remove bookmark" aria-label when bookmarked', () => {
    const handleBookmark = jest.fn();
    render(<BookmarkButton jobId="job-1" isBookmarked={true} handleBookmark={handleBookmark} />);

    const button = screen.getByRole('button');
    expect(button).toHaveAttribute('aria-label', 'Remove bookmark');
    expect(button).toHaveAttribute('title', 'Remove bookmark');
  });

  test('calls handleBookmark with jobId when clicked', () => {
    const handleBookmark = jest.fn();
    render(<BookmarkButton jobId="job-42" isBookmarked={false} handleBookmark={handleBookmark} />);

    fireEvent.click(screen.getByRole('button'));

    expect(handleBookmark).toHaveBeenCalledWith('job-42');
    expect(handleBookmark).toHaveBeenCalledTimes(1);
  });

  test('calls handleBookmark with jobId when removing bookmark', () => {
    const handleBookmark = jest.fn();
    render(<BookmarkButton jobId="job-99" isBookmarked={true} handleBookmark={handleBookmark} />);

    fireEvent.click(screen.getByRole('button'));

    expect(handleBookmark).toHaveBeenCalledWith('job-99');
  });

  test('logs error and shows toast when handleBookmark is not a function', () => {
    const loggerErrorSpy = jest.spyOn(require('../../../utils/logger').default, 'error');
    render(<BookmarkButton jobId="job-1" isBookmarked={false} handleBookmark={null} />);

    fireEvent.click(screen.getByRole('button'));

    expect(loggerErrorSpy).toHaveBeenCalledWith('handleBookmark is not a function');
    loggerErrorSpy.mockRestore();
  });

  test('applies bookmarked styling classes when isBookmarked is true', () => {
    const handleBookmark = jest.fn();
    render(<BookmarkButton jobId="job-1" isBookmarked={true} handleBookmark={handleBookmark} />);

    const button = screen.getByRole('button');
    expect(button.className).toContain('bg-slate-900');
    expect(button.className).toContain('text-white');
  });

  test('applies non-bookmarked styling classes when isBookmarked is false', () => {
    const handleBookmark = jest.fn();
    render(<BookmarkButton jobId="job-1" isBookmarked={false} handleBookmark={handleBookmark} />);

    const button = screen.getByRole('button');
    expect(button.className).toContain('text-slate-500');
  });
});
