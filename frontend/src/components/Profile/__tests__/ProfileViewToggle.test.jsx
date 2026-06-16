import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import ProfileViewToggle from '../ProfileViewToggle';

describe('ProfileViewToggle', () => {
  test('renders My View and Public View buttons', () => {
    render(<ProfileViewToggle mode="my" onChange={jest.fn()} />);

    expect(screen.getByRole('radiogroup', { name: /profile view mode/i })).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /my view/i })).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /public view/i })).toBeInTheDocument();
  });

  test('My View button is pressed when mode is "my"', () => {
    render(<ProfileViewToggle mode="my" onChange={jest.fn()} />);

    const myViewBtn = screen.getByRole('button', { name: /my view/i });
    expect(myViewBtn).toHaveAttribute('aria-pressed', 'true');

    const publicViewBtn = screen.getByRole('button', { name: /public view/i });
    expect(publicViewBtn).toHaveAttribute('aria-pressed', 'false');
  });

  test('Public View button is pressed when mode is "public"', () => {
    render(<ProfileViewToggle mode="public" onChange={jest.fn()} />);

    const myViewBtn = screen.getByRole('button', { name: /my view/i });
    expect(myViewBtn).toHaveAttribute('aria-pressed', 'false');

    const publicViewBtn = screen.getByRole('button', { name: /public view/i });
    expect(publicViewBtn).toHaveAttribute('aria-pressed', 'true');
  });

  test('calls onChange when clicking a different mode', () => {
    const onChange = jest.fn();
    render(<ProfileViewToggle mode="my" onChange={onChange} />);

    fireEvent.click(screen.getByRole('button', { name: /public view/i }));
    expect(onChange).toHaveBeenCalledTimes(1);
    expect(onChange).toHaveBeenCalledWith('public');
  });

  test('calls onChange even when clicking the already active mode (parent guards)', () => {
    const onChange = jest.fn();
    render(<ProfileViewToggle mode="my" onChange={onChange} />);

    fireEvent.click(screen.getByRole('button', { name: /my view/i }));
    // ProfileViewToggle is presentational; parent (Profile.js) handles deduplication
    expect(onChange).toHaveBeenCalledWith('my');
  });

  test('buttons are disabled when disabled prop is true', () => {
    render(<ProfileViewToggle mode="my" onChange={jest.fn()} disabled />);

    expect(screen.getByRole('button', { name: /my view/i })).toBeDisabled();
    expect(screen.getByRole('button', { name: /public view/i })).toBeDisabled();
  });

  test('buttons are not disabled by default', () => {
    render(<ProfileViewToggle mode="my" onChange={jest.fn()} />);

    expect(screen.getByRole('button', { name: /my view/i })).not.toBeDisabled();
    expect(screen.getByRole('button', { name: /public view/i })).not.toBeDisabled();
  });
});
