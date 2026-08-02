import React from 'react';
import PropTypes from 'prop-types';
import { EnvelopeIcon, PhoneIcon } from '@heroicons/react/24/outline';

// Simple email/phone format validators to prevent injection via mailto:/tel:
const EMAIL_RE = /^[^\s@<>"]+@[^\s@<>"]+\.[^\s@<>"]+$/;
const PHONE_RE = /^[+]?[\d\s\-()]{7,20}$/;

// P1-SEC: Mask email/phone for non-privileged users to prevent scraping
function maskEmail(email) {
  const [user, domain] = email.split('@');
  if (!domain) return email;
  const maskedUser = user.length <= 2 ? user[0] + '***' : user.slice(0, 2) + '***';
  return `${maskedUser}@${domain}`;
}

function maskPhone(phone) {
  if (!phone) return '';
  if (phone.length <= 4) return phone;
  return phone.slice(0, 3) + '****' + phone.slice(-2);
}

// Renders visible contact details (email / phone) for a profile.
// P1-SEC: Contact info is masked by default; full info shown only when `reveal` is true.
export default function ContactInfo({ email, phone_number, reveal = false }) {
  const hasEmail = Boolean(email) && EMAIL_RE.test(email);
  const hasPhone = Boolean(phone_number) && PHONE_RE.test(phone_number);

  if (!hasEmail && !hasPhone) {
    return null;
  }

  const displayEmail = reveal ? email : maskEmail(email);
  const displayPhone = reveal ? phone_number : maskPhone(phone_number);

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
            {displayEmail}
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
            {displayPhone}
          </a>
        </div>
      )}
    </div>
  );
}

ContactInfo.propTypes = {
  email: PropTypes.string,
  phone_number: PropTypes.string,
  reveal: PropTypes.bool,
};

ContactInfo.defaultProps = {
  email: null,
  phone_number: null,
  reveal: false,
};
