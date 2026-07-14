import React from 'react';
import { Link } from 'react-router-dom';

// Stub: Breadcrumbs component was removed. Minimal placeholder.
export const Breadcrumbs = ({ items = [], className = '' }) => {
  if (!Array.isArray(items) || items.length === 0) return null;
  return (
    <nav className={`flex items-center gap-2 text-sm text-gray-500 ${className}`} aria-label="Breadcrumb">
      {items.map((item, idx) => {
        const isLast = idx === items.length - 1;
        return (
          <React.Fragment key={idx}>
            {item.href && !isLast ? (
              <Link to={item.href} className="hover:text-gray-700">{item.label}</Link>
            ) : (
              <span className={isLast ? 'text-gray-900 font-medium' : ''}>{item.label}</span>
            )}
            {!isLast && <span className="text-gray-300">/</span>}
          </React.Fragment>
        );
      })}
    </nav>
  );
};

export default Breadcrumbs;
