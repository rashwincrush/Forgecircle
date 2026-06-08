import React from 'react';
import { Link } from 'react-router-dom';
import { ChevronRight, Home } from 'lucide-react';
import { cn } from '../../lib/utils';

/**
 * Breadcrumbs - Accessible navigation breadcrumbs
 *
 * @param {Array<{label: string, href?: string}>} items - Breadcrumb segments
 * @param {string} className - Additional classes
 * @param {boolean} showHome - Show home icon as first item
 */
export function Breadcrumbs({ items = [], className, showHome = true }) {
  if (!items || items.length === 0) return null;

  return (
    <nav aria-label="Breadcrumb" className={cn('py-3', className)}>
      <ol className="flex flex-wrap items-center gap-2 text-sm text-gray-500">
        {showHome && (
          <li className="flex items-center">
            <Link
              to="/dashboard"
              className="flex items-center hover:text-ocean-600 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 rounded"
              aria-label="Home"
            >
              <Home className="w-4 h-4" />
            </Link>
            <ChevronRight className="w-4 h-4 mx-1 text-gray-400" aria-hidden="true" />
          </li>
        )}
        {items.map((item, index) => {
          const isLast = index === items.length - 1;
          return (
            <li key={index} className="flex items-center">
              {item.href && !isLast ? (
                <>
                  <Link
                    to={item.href}
                    className="hover:text-ocean-600 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 rounded px-1"
                  >
                    {item.label}
                  </Link>
                  <ChevronRight className="w-4 h-4 mx-1 text-gray-400" aria-hidden="true" />
                </>
              ) : (
                <span
                  className={cn(
                    'font-medium',
                    isLast ? 'text-gray-900' : 'text-gray-500'
                  )}
                  aria-current={isLast ? 'page' : undefined}
                >
                  {item.label}
                </span>
              )}
            </li>
          );
        })}
      </ol>
    </nav>
  );
}

export default Breadcrumbs;
