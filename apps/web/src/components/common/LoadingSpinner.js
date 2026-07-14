import React from 'react';
import './LoadingSpinner.css';

const LoadingSpinner = ({ message = 'Loading...' }) => {
  return (
    <div
      className="flex flex-col items-center justify-center py-6"
      role="status"
      aria-live="polite"
    >
      <div
        className="loading-spinner-logo h-[60px] w-[60px] mb-4 rounded-full border-4 border-ocean-200 border-t-ocean-600 animate-spin"
        aria-label="Loading"
      />
      <p className="text-sm text-slate-500">{message}</p>
    </div>
  );
};

export default LoadingSpinner;
