import React from 'react';
import PropTypes from 'prop-types';
import { EnvelopeIcon, PhoneIcon } from '@heroicons/react/24/outline';

// Simple email/phone format validators to prevent injection via mailto:/tel:
const EMAIL_RE = /^[^\s@<>"]+@[^\s@<>"]+\.[^\s@<>"]+$/;
const PHONE_RE = /^[+]?[\d\s\-()]{7,20}$/;

// Renders visible contact details (email / phone) for a profile.
export default function ContactInfo({ email, phone_number }) {
  const hasEmail = Boolean(email) && EMAIL_RE.test(email);
  const hasPhone = Boolean(phone_number) && PHONE_RE.test(phone_number);

  if (!hasEmail && !hasPhone) {
    return null;
  }

  return (
    <div data-testid="contact-info" className="space-y-3 text-sm" style={{ color: 'var(--fc-text-body)' }}>
      {hasEmail && (
        <div className="flex items-center" data-testid="contact-email">
          <EnvelopeIcon className="h-5 w-5 mr-3" style={{ color: 'var(--fc-primary)' }} aria-hidden="true" />
          <a
            href={`mailto:${email}`}
            style={{ color: 'var(--fc-primary)' }}
            className="font-medium hover:underline break-all"
          >
            {email}
          </a>
        </div>
      )}
      {hasPhone && (
        <div className="flex items-center" data-testid="contact-phone">
          <PhoneIcon className="h-5 w-5 mr-3" style={{ color: 'var(--fc-primary)' }} aria-hidden="true" />
          <a
            href={`tel:${phone_number}`}
            style={{ color: 'var(--fc-primary)' }}
            className="font-medium hover:underline"
          >
            {phone_number}
          </a>
        </div>
      )}
    </div>
  );
}

ContactInfo.propTypes = {
  email: PropTypes.string,
  phone_number: PropTypes.string,
};

ContactInfo.defaultProps = {
  email: null,
  phone_number: null,
};
