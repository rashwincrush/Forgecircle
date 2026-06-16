import React from 'react';
import { PRODUCT_NAME } from '../../constants/branding';

/**
 * Forgecircle product logo.
 * Uses the real logo image from /public/logo.jpeg.
 * showLabel: renders the wordmark text beside the logo mark.
 */
const Logo = ({ className = 'h-24 w-24', alt = PRODUCT_NAME, showLabel = false }) => {
  return (
    <div
      className={`flex items-center justify-center ${showLabel ? 'gap-2' : ''}`}
      aria-label={alt}
      role="img"
    >
      <img
        src="/Forgecircle logo.png"
        alt={alt}
        className={`shrink-0 object-contain rounded-lg ${className}`}
      />
      {showLabel && (
        <span className="text-lg font-semibold text-gray-900 whitespace-nowrap">{PRODUCT_NAME}</span>
      )}
    </div>
  );
};

export default Logo;
