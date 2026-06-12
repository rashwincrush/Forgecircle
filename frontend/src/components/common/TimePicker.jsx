import React from 'react';
import { cn } from '../../lib/utils';
import { Clock } from 'lucide-react';

/**
 * Simple, robust TimePicker using native <input type="time">.
 * Replaces the previous custom dropdown implementation which suffered from
 * scroll/portal/focus race conditions that caused the picker to close immediately.
 */
export default function TimePicker({
  label,
  name,
  value,
  onChange,
  required = false,
  error = false,
  testId,
}) {
  return (
    <div className="relative">
      {label && (
        <label
          htmlFor={name}
          className={cn(
            'block text-sm font-medium mb-2',
            error ? 'text-red-600' : 'text-gray-700'
          )}
        >
          {label}
          {required && <span className="text-red-500 ml-0.5">*</span>}
        </label>
      )}
      <div className="relative">
        <input
          id={name}
          name={name}
          type="time"
          value={value || ''}
          onChange={onChange}
          required={required}
          data-testid={testId}
          className={cn(
            'w-full px-3 py-2 pr-10 rounded-lg border text-sm bg-white transition-colors',
            error
              ? 'border-red-500 text-red-900'
              : 'border-gray-300 text-gray-900 hover:border-gray-400 focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500'
          )}
        />
        <Clock className="absolute right-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400 pointer-events-none" />
      </div>
    </div>
  );
}
