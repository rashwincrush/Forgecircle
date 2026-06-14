import React from 'react';
import clsx from 'clsx';

/**
 * Reusable skeleton loader for mentorship panels.
 * Mimics the shape of mentor/relationship cards to reduce layout shift.
 */

export function MentorCardSkeleton({ count = 4 }) {
  return (
    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
      {Array.from({ length: count }).map((_, i) => (
        <div
          key={i}
          className="border rounded-xl p-4 bg-white shadow-sm animate-pulse"
          aria-hidden="true"
        >
          <div className="flex items-start gap-3">
            <div className="w-12 h-12 rounded-full bg-slate-200 flex-shrink-0" />
            <div className="flex-1 space-y-2">
              <div className="h-4 bg-slate-200 rounded w-3/4" />
              <div className="h-3 bg-slate-200 rounded w-1/2" />
              <div className="h-3 bg-slate-200 rounded w-2/3" />
            </div>
          </div>
          <div className="mt-4 flex gap-2">
            <div className="h-9 bg-slate-200 rounded-md flex-1" />
            <div className="h-9 bg-slate-200 rounded-md w-24" />
          </div>
        </div>
      ))}
    </div>
  );
}

export function RelationshipCardSkeleton({ count = 3 }) {
  return (
    <div className="space-y-4">
      {Array.from({ length: count }).map((_, i) => (
        <div
          key={i}
          className="border rounded-xl p-4 bg-white shadow-sm animate-pulse"
          aria-hidden="true"
        >
          <div className="flex items-start gap-3">
            <div className="w-12 h-12 rounded-full bg-slate-200 flex-shrink-0" />
            <div className="flex-1 space-y-2">
              <div className="h-4 bg-slate-200 rounded w-1/3" />
              <div className="h-3 bg-slate-200 rounded w-1/4" />
            </div>
          </div>
          <div className="mt-4 flex gap-2 justify-end">
            <div className="h-9 bg-slate-200 rounded-md w-24" />
            <div className="h-9 bg-slate-200 rounded-md w-24" />
          </div>
        </div>
      ))}
    </div>
  );
}

export function RequestCardSkeleton({ count = 3 }) {
  return (
    <div className="space-y-4">
      {Array.from({ length: count }).map((_, i) => (
        <div
          key={i}
          className="border rounded-xl p-4 bg-white shadow-sm animate-pulse"
          aria-hidden="true"
        >
          <div className="flex items-start gap-3">
            <div className="w-12 h-12 rounded-full bg-slate-200 flex-shrink-0" />
            <div className="flex-1 space-y-2">
              <div className="h-4 bg-slate-200 rounded w-2/3" />
              <div className="h-3 bg-slate-200 rounded w-1/3" />
            </div>
          </div>
          <div className="mt-4 flex gap-2 justify-end">
            <div className="h-9 bg-slate-200 rounded-md w-20" />
            <div className="h-9 bg-slate-200 rounded-md w-20" />
          </div>
        </div>
      ))}
    </div>
  );
}
