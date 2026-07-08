import React, { memo, useMemo } from 'react';
import PropTypes from 'prop-types';
import PenpotDirectoryCard from './PenpotDirectoryCard';
import DirectoryListRow from './DirectoryListRow';
import DirectorySkeleton from './DirectorySkeleton';
import { useAvatars } from '../../hooks/useAvatar';

function DirectoryGrid({ items = [], meId, currentTab = 'all', onChanged, compact = false, loading = false, viewMode = 'grid' }) {
  const ids = useMemo(
    () => (Array.isArray(items) ? items.map((p) => p.id).filter(Boolean) : []),
    [items]
  );

  const { avatarUrls, loading: avatarsLoading } = useAvatars(ids, {
    useSignedUrls: true,
    autoFetch: ids.length > 0,
  });

  const isLoading = loading || avatarsLoading;

  if (isLoading) {
    return <DirectorySkeleton viewMode={viewMode} count={compact ? 4 : 6} />;
  }

  if (!Array.isArray(items) || items.length === 0) {
    return (
      <div
        data-testid="directory-empty-state"
        className="p-12 sm:p-16 text-center shadow-sm"
        style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)' }}
      >
        <div className="mx-auto max-w-md">
          <div className="mx-auto h-16 w-16 rounded-full flex items-center justify-center mb-4" style={{ background: 'var(--fc-gray-pill)' }}>
            <svg className="h-8 w-8" style={{ color: 'var(--fc-text-light)' }} fill="none" viewBox="0 0 24 24" stroke="currentColor" aria-hidden="true">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M17 20h5v-2a3 3 0 00-5.356-1.857M17 20H7m10 0v-2c0-.656-.126-1.283-.356-1.857M7 20H2v-2a3 3 0 015.356-1.857M7 20v-2c0-.656.126-1.283.356-1.857m0 0a5.002 5.002 0 019.288 0M15 7a3 3 0 11-6 0 3 3 0 016 0zm6 3a2 2 0 11-4 0 2 2 0 014 0zM7 10a2 2 0 11-4 0 2 2 0 014 0z" />
            </svg>
          </div>
          <h3 className="text-lg font-bold mb-2" style={{ color: 'var(--fc-text-heading)' }}>No members found</h3>
          <p className="text-sm" style={{ color: 'var(--fc-text-muted)' }}>
            Try adjusting your filters or search criteria to find more people.
          </p>
        </div>
      </div>
    );
  }

  // List view
  if (viewMode === 'list') {
    return (
      <div className="space-y-3" data-testid="directory-list">
        {items.map((profile) => (
          <DirectoryListRow
            key={profile.id}
            profile={profile}
            avatarUrl={avatarUrls[profile.id] || null}
            meId={meId}
            currentTab={currentTab}
            onChanged={onChanged}
          />
        ))}
      </div>
    );
  }

  // Grid view: 3 cards per row on desktop
  return (
    <div className="grid grid-cols-1 gap-4 md:grid-cols-2 xl:grid-cols-3" data-testid="directory-grid">
      {items.map((profile) => (
        <PenpotDirectoryCard
          key={profile.id}
          profile={profile}
          avatarUrl={avatarUrls[profile.id] || null}
          meId={meId}
          onChanged={onChanged}
        />
      ))}
    </div>
  );
}

DirectoryGrid.propTypes = {
  items: PropTypes.array,
  meId: PropTypes.string,
  currentTab: PropTypes.string,
  onChanged: PropTypes.func,
  compact: PropTypes.bool,
  loading: PropTypes.bool,
  viewMode: PropTypes.oneOf(['grid', 'list']),
};

DirectoryGrid.defaultProps = {
  viewMode: 'grid',
};

export default memo(DirectoryGrid);
