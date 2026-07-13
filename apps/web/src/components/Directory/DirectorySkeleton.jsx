import React, { memo } from 'react';
import PropTypes from 'prop-types';

/**
 * DirectorySkeleton — Premium skeleton loading state for the directory grid.
 * Replaces the spinner with animated placeholder cards that match the card layout.
 */
function SkeletonCard() {
  return (
    <div className="overflow-hidden" style={{ border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', background: 'var(--fc-surface)', boxShadow: 'var(--fc-shadow-card)' }} aria-hidden="true">
      {/* Top accent bar skeleton */}
      <div className="h-1" style={{ background: 'var(--fc-divider)' }} />

      <div className="p-4 sm:p-5">
        {/* Header: avatar + name */}
        <div className="flex items-start gap-4 mb-3.5">
          <div className="flex-shrink-0 h-[100px] w-[100px] rounded-full animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
          <div className="flex-1 min-w-0 space-y-2">
            <div className="h-4 w-3/4 rounded-md animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
            <div className="h-3 w-1/2 rounded-md animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
            <div className="h-3 w-2/3 rounded-md animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
          </div>
        </div>

        {/* Chip rows */}
        <div className="flex flex-wrap gap-1.5 mb-2">
          <div className="h-6 w-20 rounded-lg animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
          <div className="h-6 w-24 rounded-lg animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
        </div>
        <div className="flex flex-wrap gap-1.5 mb-4">
          <div className="h-5 w-16 rounded-md animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
          <div className="h-5 w-20 rounded-md animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
        </div>

        {/* Action row */}
        <div className="flex gap-2 pt-3" style={{ borderTop: '1px solid var(--fc-divider)' }}>
          <div className="h-9 flex-1 rounded-lg animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
          <div className="h-9 w-24 rounded-lg animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
        </div>
      </div>
    </div>
  );
}

function SkeletonListRow() {
  return (
    <div className="flex items-start gap-4 p-4" style={{ border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', background: 'var(--fc-surface)', boxShadow: 'var(--fc-shadow-card)' }} aria-hidden="true">
      <div className="flex-shrink-0 h-14 w-14 rounded-full animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
      <div className="flex-1 min-w-0 space-y-2">
        <div className="h-4 w-1/3 rounded-md animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
        <div className="h-3 w-1/4 rounded-md animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
        <div className="flex gap-1.5">
          <div className="h-5 w-16 rounded-md animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
          <div className="h-5 w-20 rounded-md animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
        </div>
        <div className="flex gap-2 mt-2">
          <div className="h-8 w-28 rounded-lg animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
          <div className="h-8 w-20 rounded-lg animate-pulse" style={{ background: 'var(--fc-gray-pill)' }} />
        </div>
      </div>
    </div>
  );
}

function DirectorySkeleton({ viewMode = 'grid', count = 8 }) {
  const items = Array.from({ length: count }, (_, i) => i);

  if (viewMode === 'list') {
    return (
      <div className="space-y-3" role="status" aria-live="polite" data-testid="directory-skeleton">
        {items.map((i) => <SkeletonListRow key={i} />)}
        <span className="sr-only">Loading profiles...</span>
      </div>
    );
  }

  return (
    <div
      className="grid grid-cols-1 gap-6 sm:grid-cols-2 xl:grid-cols-3 2xl:grid-cols-4"
      role="status"
      aria-live="polite"
      data-testid="directory-skeleton"
    >
      {items.map((i) => <SkeletonCard key={i} />)}
      <span className="sr-only">Loading profiles...</span>
    </div>
  );
}

DirectorySkeleton.propTypes = {
  viewMode: PropTypes.oneOf(['grid', 'list']),
  count: PropTypes.number,
};

export default memo(DirectorySkeleton);
