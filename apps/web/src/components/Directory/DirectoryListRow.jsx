import React, { memo, useMemo } from 'react';
import PropTypes from 'prop-types';
import { useNavigate } from 'react-router-dom';
import { CheckBadgeIcon, ChevronRightIcon, MapPinIcon, BookmarkIcon } from '@heroicons/react/24/outline';
import ConnectionCTA from '../shared/ConnectionCTA';
import { DegreeChip, DeptChip, CompanyChip, PositionChip } from '../shared/Chips';
import { Button } from '../shared/Buttons';
import Avatar from '../common/Avatar';
import { formatBatchLabel } from '../../utils/batchYear';
import { logDirectoryAction, logProfileView } from '../../services/directoryApi';
import useBookmark from '../../hooks/useBookmark';

function toTitleCase(str) {
  if (!str) return str;
  return str.toLowerCase().split(' ').map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(' ');
}

/**
 * DirectoryListRow — Compact horizontal row for list view mode.
 * Reuses the same data shape as DirectoryCardSplit.
 * Shows avatar, name, batch, key chips, and connection actions inline.
 */
function DirectoryListRow({ meId, profile, avatarUrl, currentTab = 'all', onChanged }) {
  const navigate = useNavigate();
  const rel = useMemo(() => profile?.rel || { status: null, pending_side: null }, [profile?.rel]);
  const { bookmarked, toggling, toggle: toggleBookmark } = useBookmark(profile?.id, meId);

  const displayName = useMemo(() => {
    const fn = (profile.full_name || '').trim();
    if (fn) return toTitleCase(fn);
    const first = (profile.first_name || '').trim();
    const last = (profile.last_name || '').trim();
    const combined = `${first} ${last}`.trim();
    return combined ? toTitleCase(combined) : 'Alumni';
  }, [profile.full_name, profile.first_name, profile.last_name]);

  const company = profile.company_name ?? profile.current_company ?? profile.company ?? null;
  const position = profile.current_job_title ?? profile.current_title ?? profile.job_title ?? null;
  const batch = profile.graduation_year ?? profile.expected_graduation_year ?? profile.batch_year ?? profile.batch ?? null;
  const location = profile.location ?? [profile.location_city, profile.location_country].filter(Boolean).join(', ') ?? null;
  const degreeLabel = profile.degree_program || null;
  const departmentLabel = profile.department || null;

  // Skills: parse from array or JSON string, show 2-5 chips
  const skills = useMemo(() => {
    let raw = profile.skills;
    if (Array.isArray(raw)) return raw.filter(Boolean).slice(0, 5);
    if (typeof raw === 'string' && raw.trim()) {
      try {
        const parsed = JSON.parse(raw);
        if (Array.isArray(parsed)) return parsed.filter(Boolean).slice(0, 5);
      } catch (_) {
        return raw.split(',').map((s) => s.trim()).filter(Boolean).slice(0, 5);
      }
    }
    return [];
  }, [profile.skills]);

  const isMentor = Boolean(profile.is_mentor);

  const message = () => navigate(`/messages?peer=${profile.id}`);
  const viewProfile = () => {
    logProfileView(profile.id, 'directory_list');
    logDirectoryAction('profile_view', profile.id);
    navigate(`/directory/${profile.id}`);
  };
  const handleBookmark = async () => {
    const result = await toggleBookmark();
    if (result?.success) {
      logDirectoryAction(result.action === 'added' ? 'bookmark_add' : 'bookmark_remove', profile.id);
      onChanged?.();
    }
  };

  return (
    <div
      className="group flex items-start gap-4 transition-all duration-200"
      role="article"
      data-testid="directory-list-row"
      aria-label={`${displayName} profile row`}
      style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', boxShadow: 'var(--fc-shadow-card)' }}
      onMouseEnter={(e) => { e.currentTarget.style.boxShadow = 'var(--fc-shadow-elevated)'; e.currentTarget.style.borderColor = 'var(--fc-text-light)'; }}
      onMouseLeave={(e) => { e.currentTarget.style.boxShadow = 'var(--fc-shadow-card)'; e.currentTarget.style.borderColor = 'var(--fc-border)'; }}
    >
      {/* Avatar */}
      <div className="flex-shrink-0">
        <Avatar
          src={avatarUrl || profile.avatar_url || null}
          alt={`${displayName} profile photo`}
          size={56}
          version={profile?.updated_at}
          loading="lazy"
          className="ring-2 transition-all duration-200"
          style={{ '--tw-ring-color': 'var(--fc-border)' }}
        />
      </div>

      {/* Main content */}
      <div className="flex-1 min-w-0">
        {/* Name + verified */}
        <div className="flex items-center gap-1.5 mb-0.5">
          <h3 className="text-sm font-bold truncate" style={{ color: 'var(--fc-text-heading)' }} title={displayName}>
            {displayName}
            {isMentor && (
              <span className="ml-1.5 text-xs font-semibold" style={{ color: 'var(--fc-primary)' }}>
                · Mentor
              </span>
            )}
          </h3>
          {profile.is_verified && (
            <CheckBadgeIcon className="h-4 w-4 shrink-0" style={{ color: 'var(--fc-primary)' }} aria-label="Verified" title="Verified profile" />
          )}
          {batch && (
            <span className="text-xs font-medium" style={{ color: 'var(--fc-text-muted)' }} title={formatBatchLabel(batch)}>
              {formatBatchLabel(batch)}
            </span>
          )}
          {/* Bookmark button */}
          {meId && profile.id !== meId && (
            <button
              type="button"
              onClick={handleBookmark}
              disabled={toggling}
              className="ml-auto shrink-0 p-1 rounded-md transition-all hover:bg-slate-100 disabled:opacity-50"
              style={{ color: bookmarked ? 'var(--fc-primary)' : 'var(--fc-text-light)' }}
              aria-label={bookmarked ? `Remove bookmark for ${displayName}` : `Bookmark ${displayName}`}
              aria-pressed={bookmarked}
              data-testid="bookmark-button"
              title={bookmarked ? 'Bookmarked' : 'Save profile'}
            >
              <BookmarkIcon className="h-4 w-4" fill={bookmarked ? 'currentColor' : 'none'} aria-hidden="true" />
            </button>
          )}
        </div>

        {/* Location */}
        {location && (
          <div className="flex items-center gap-1 text-xs mb-1.5" style={{ color: 'var(--fc-text-muted)' }}>
            <MapPinIcon className="h-3.5 w-3.5" style={{ color: 'var(--fc-text-light)' }} aria-hidden="true" />
            <span className="truncate">{location}</span>
          </div>
        )}

        {/* Chips */}
        <div className="flex flex-wrap gap-1.5 mb-2">
          {degreeLabel && <DegreeChip primary>{degreeLabel}</DegreeChip>}
          {departmentLabel && <DeptChip>{departmentLabel}</DeptChip>}
          {position && <PositionChip>{position}</PositionChip>}
          {company && <CompanyChip>{company}</CompanyChip>}
        </div>

        {/* Skills chips */}
        {skills.length > 0 && (
          <div className="flex flex-wrap gap-1.5 mb-2">
            {skills.map((skill) => (
              <span
                key={skill}
                className="rounded-full px-2.5 py-1 text-xs font-medium truncate"
                style={{ background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' }}
                title={skill}
              >
                {skill}
              </span>
            ))}
          </div>
        )}

        {/* Actions */}
        <div className="flex items-center gap-2">
          <ConnectionCTA
            meId={meId}
            peerId={profile.id}
            rel={rel}
            currentTab={currentTab}
            scope="directory"
            onChanged={onChanged}
            onMessage={message}
            profileName={displayName}
            compact
          />
          <Button
            variant="ghost"
            size="sm"
            onClick={viewProfile}
            className="shrink-0"
            style={{ color: 'var(--fc-primary)' }}
            onMouseEnter={(e) => { e.currentTarget.style.background = 'var(--fc-primary-soft)'; }}
            onMouseLeave={(e) => { e.currentTarget.style.background = 'transparent'; }}
            aria-label={`View ${displayName}'s full profile`}
            data-testid="view-profile-button"
            rightIcon={<ChevronRightIcon className="h-3.5 w-3.5" aria-hidden="true" />}
          >
            View
          </Button>
        </div>
      </div>
    </div>
  );
}

DirectoryListRow.propTypes = {
  meId: PropTypes.string,
  profile: PropTypes.object.isRequired,
  avatarUrl: PropTypes.string,
  currentTab: PropTypes.string,
  onChanged: PropTypes.func,
};

export default memo(DirectoryListRow);
