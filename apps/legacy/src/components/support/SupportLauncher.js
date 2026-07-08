import React from 'react';
import PropTypes from 'prop-types';
import { QuestionMarkCircleIcon } from '@heroicons/react/24/outline';

export default function SupportLauncher({ onClick, isOpen, unreadCount = 0 }) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-label={isOpen ? 'Close Help and Feedback' : 'Open Help and Feedback'}
      aria-expanded={isOpen}
      aria-haspopup="dialog"
      className="inline-flex items-center justify-center rounded-full bg-indigo-600 text-white shadow-lg hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-2 transition w-12 h-12 sm:w-14 sm:h-14"
    >
      <QuestionMarkCircleIcon className="h-6 w-6" aria-hidden="true" />
      {unreadCount > 0 && (
        <span
          className="absolute -top-1 -right-1 inline-flex items-center justify-center rounded-full bg-red-500 text-white text-xs font-bold h-5 w-5 border-2 border-white"
          aria-label={`${unreadCount} unread tickets`}
        >
          {unreadCount > 9 ? '9+' : unreadCount}
        </span>
      )}
    </button>
  );
}

SupportLauncher.propTypes = {
  onClick: PropTypes.func.isRequired,
  isOpen: PropTypes.bool.isRequired,
  unreadCount: PropTypes.number,
};
