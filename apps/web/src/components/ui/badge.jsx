import React from 'react';

// Stub: Badge was removed. Minimal placeholder.
export const Badge = ({ children, variant = 'default', className = '', ...rest }) => {
  const variants = {
    default: 'bg-gray-100 text-gray-800',
    success: 'bg-green-100 text-green-800',
    warning: 'bg-amber-100 text-amber-800',
    error: 'bg-red-100 text-red-800',
    info: 'bg-blue-100 text-blue-800',
  };
  return (
    <span className={`inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium ${variants[variant] || variants.default} ${className}`} {...rest}>
      {children}
    </span>
  );
};

export default Badge;
