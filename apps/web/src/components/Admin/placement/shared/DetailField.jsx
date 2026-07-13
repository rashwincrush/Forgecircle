import React from 'react';

export default function DetailField({ label, value, testId, children }) {
  return (
    <div className="group">
      <dt className="text-xs font-semibold uppercase tracking-wider text-gray-500 mb-1">
        {label}
      </dt>
      <dd
        data-testid={testId}
        className="text-sm text-gray-900 leading-relaxed break-words"
      >
        {children || value || '—'}
      </dd>
    </div>
  );
}
