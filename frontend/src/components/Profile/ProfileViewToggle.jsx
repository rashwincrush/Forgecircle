import React from 'react';
import { EyeIcon, UserIcon } from '@heroicons/react/24/outline';

/**
 * ProfileViewToggle - Segmented control for switching between My View and Public View
 *
 * @param {Object} props
 * @param {('my'|'public')} props.mode - Current view mode
 * @param {Function} props.onChange - Callback when mode changes (receives new mode)
 * @param {boolean} props.disabled - Whether the toggle is disabled
 */
export default function ProfileViewToggle({ mode, onChange, disabled = false }) {
  return (
    <div
      className="inline-flex bg-gray-100 rounded-lg p-1 gap-1"
      role="radiogroup"
      aria-label="Profile view mode"
    >
      <button
        type="button"
        onClick={() => onChange('my')}
        disabled={disabled}
        aria-pressed={mode === 'my'}
        className={`
          flex items-center gap-2 px-4 py-2 rounded-md text-sm font-medium transition-all
          ${mode === 'my'
            ? 'bg-white text-ocean-700 shadow-sm ring-1 ring-gray-200'
            : 'text-gray-600 hover:text-gray-800 hover:bg-gray-200/50'
          }
          ${disabled ? 'opacity-50 cursor-not-allowed' : 'cursor-pointer'}
        `}
      >
        <UserIcon className="w-4 h-4" aria-hidden="true" />
        <span>My View</span>
      </button>

      <button
        type="button"
        onClick={() => onChange('public')}
        disabled={disabled}
        aria-pressed={mode === 'public'}
        className={`
          flex items-center gap-2 px-4 py-2 rounded-md text-sm font-medium transition-all
          ${mode === 'public'
            ? 'bg-white text-ocean-700 shadow-sm ring-1 ring-gray-200'
            : 'text-gray-600 hover:text-gray-800 hover:bg-gray-200/50'
          }
          ${disabled ? 'opacity-50 cursor-not-allowed' : 'cursor-pointer'}
        `}
      >
        <EyeIcon className="w-4 h-4" aria-hidden="true" />
        <span>Public View</span>
      </button>
    </div>
  );
}
