import React from 'react';
import { render, screen } from '@testing-library/react';
import ContactInfo from '../ContactInfo';

describe('ContactInfo', () => {
  test('renders email and phone when provided', () => {
    render(<ContactInfo email="alice@example.com" phone_number="+1234567890" />);

    expect(screen.getByTestId('contact-info')).toBeInTheDocument();
    expect(screen.getByTestId('contact-email')).toHaveTextContent('alice@example.com');
    expect(screen.getByTestId('contact-phone')).toHaveTextContent('+1234567890');
    expect(screen.getByText('alice@example.com')).toHaveAttribute('href', 'mailto:alice@example.com');
    expect(screen.getByText('+1234567890')).toHaveAttribute('href', 'tel:+1234567890');
  });

  test('renders only email when phone is missing', () => {
    render(<ContactInfo email="bob@example.com" />);

    expect(screen.getByTestId('contact-email')).toBeInTheDocument();
    expect(screen.queryByTestId('contact-phone')).not.toBeInTheDocument();
  });

  test('renders only phone when email is missing', () => {
    render(<ContactInfo phone_number="+9876543210" />);

    expect(screen.queryByTestId('contact-email')).not.toBeInTheDocument();
    expect(screen.getByTestId('contact-phone')).toBeInTheDocument();
  });

  test('returns null when both email and phone are missing', () => {
    const { container } = render(<ContactInfo />);
    expect(container.firstChild).toBeNull();
  });

  test('returns null when email and phone are empty strings', () => {
    const { container } = render(<ContactInfo email="" phone_number="" />);
    expect(container.firstChild).toBeNull();
  });
});
