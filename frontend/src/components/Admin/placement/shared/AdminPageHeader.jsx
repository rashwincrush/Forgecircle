import React from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeftIcon } from '@heroicons/react/24/outline';

export default function AdminPageHeader({
  title,
  subtitle,
  backTo,
  backLabel = 'Back',
  actions,
  status,
  statusComponent,
  children,
}) {
  return (
    <div className="space-y-4">
      {backTo && (
        <Link
          to={backTo}
          className="inline-flex items-center text-sm text-ocean-600 hover:text-ocean-700 hover:underline transition-colors"
        >
          <ArrowLeftIcon className="w-4 h-4 mr-1" />
          {backLabel}
        </Link>
      )}

      <div className="flex flex-col lg:flex-row lg:items-start lg:justify-between gap-4">
        <div className="space-y-1 min-w-0">
          <div className="flex flex-wrap items-center gap-3">
            <h1 className="text-2xl font-bold text-gray-900 tracking-tight">{title}</h1>
            {statusComponent}
          </div>
          {subtitle && <p className="text-sm text-gray-500 max-w-2xl">{subtitle}</p>}
          {children}
        </div>

        {actions && (
          <div className="flex flex-wrap items-start gap-2 lg:justify-end">
            {actions}
          </div>
        )}
      </div>
    </div>
  );
}
