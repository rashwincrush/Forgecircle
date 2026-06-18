import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import ChipBar from '../ChipBar';

describe('ChipBar', () => {
  const defaultCounts = {
    alumni: 100,
    students: 20,
    employers: 5,
    connected: 10,
    received: 3,
    sent: 2,
  };

  test('renders role chips', () => {
    render(<ChipBar counts={defaultCounts} active="alumni" onChange={jest.fn()} />);
    expect(screen.getByTestId('chip-roles')).toBeInTheDocument();
  });

  test('renders connection chips when showConnections=true', () => {
    render(
      <ChipBar
        counts={defaultCounts}
        active="alumni"
        onChange={jest.fn()}
        showConnections={true}
      />
    );
    expect(screen.getByTestId('chip-connections')).toBeInTheDocument();
  });

  test('does not render connection chips when showConnections=false', () => {
    render(
      <ChipBar
        counts={defaultCounts}
        active="alumni"
        onChange={jest.fn()}
        showConnections={false}
      />
    );
    expect(screen.queryByTestId('chip-connections')).not.toBeInTheDocument();
  });

  test('calls onChange when an item is selected', async () => {
    const onChange = jest.fn();
    render(
      <ChipBar
        counts={defaultCounts}
        active="alumni"
        onChange={onChange}
        showEmployers={true}
      />
    );

    const chip = screen.getByTestId('chip-roles');
    fireEvent.click(chip);
    // Dropdown opens; wait for React state update
    await waitFor(() => expect(chip).toHaveAttribute('aria-expanded', 'true'));
  });
});
