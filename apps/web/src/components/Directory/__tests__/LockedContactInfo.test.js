import React from 'react';
import { render, screen } from '@testing-library/react';
import LockedContactInfo from '../LockedContactInfo';

describe('LockedContactInfo', () => {
  test('renders locked contact info UI', () => {
    render(<LockedContactInfo />);

    expect(screen.getByTestId('locked-contact-info')).toBeInTheDocument();
    expect(screen.getByText('Contact details locked')).toBeInTheDocument();
    expect(screen.getByText('Connect to view contact details.')).toBeInTheDocument();
  });
});
