import React from 'react';
import { LockClosedIcon } from '@heroicons/react/24/outline';

// Displayed when contact details are not visible to the current viewer.
export default function LockedContactInfo() {
  return (
    <div data-testid="locked-contact-info" className="flex items-center space-x-3 text-sm" style={{ color: 'var(--fc-text-body)' }}>
      <div className="flex h-9 w-9 items-center justify-center rounded-full" style={{ background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' }}>
        <LockClosedIcon className="h-5 w-5" aria-hidden="true" />
      </div>
      <div>
        <p className="font-medium" style={{ color: 'var(--fc-text-heading)' }}>Contact details locked</p>
        <p className="text-xs" style={{ color: 'var(--fc-text-muted)' }}>Connect to view contact details.</p>
      </div>
    </div>
  );
}
