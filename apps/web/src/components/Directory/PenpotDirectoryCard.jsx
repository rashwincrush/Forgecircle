import React, { memo, useMemo } from 'react';
import PropTypes from 'prop-types';
import { useNavigate } from 'react-router-dom';
import { CheckBadgeIcon, BookmarkIcon } from '@heroicons/react/24/outline';
import Avatar from '../common/Avatar';
import {
  idempotentConnect,
  cancelPending,
  acceptPending,
  declinePending,
} from '../../utils/connections';
import { useAuth } from '../../contexts/AuthContext';
import { logDirectoryAction, logProfileView } from '../../services/directoryApi';
import useBookmark from '../../hooks/useBookmark';

function toTitleCase(str) {
  if (!str) return str;
  return str.toLowerCase().split(' ').map((w) => w.charAt(0).toUpperCase() + w.slice(1)).join(' ');
}

function getInitials(name) {
  if (!name) return '?';
  const parts = name.split(' ').filter(Boolean);
  if (parts.length === 0) return '?';
  if (parts.length === 1) return parts[0][0].toUpperCase();
  return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
}

// Directory accents use the same locked monochrome tokens as the rest of the app.
const AVATAR_BG = 'var(--fc-primary)';
const ACCENT_BAR_COLOR = 'var(--fc-primary)';

/**
 * PenpotDirectoryCard — Premium alumni card matching the Penpot template.
 *
 * Visual structure:
 * - Thin colored top accent line
 * - 56px avatar circle (initials fallback)
 * - Name + verified badge
 * - BATCH 2015 uppercase label
 * - 2-col chip grid (degree, dept, role, company)
 * - Location text
 * - Connection-state explanation text
 * - State pill (Connected / Request sent / Open to connect / Incoming request)
 * - State-specific actions
 *
 * Reuses existing connection mutation logic from utils/connections.
 * Does NOT expose email/phone. Message is gated by connection status.
 */
function PenpotDirectoryCard({ meId, profile, avatarUrl, onChanged }) {
  const navigate = useNavigate();
  const { isFullyApproved, approvalStatus } = useAuth();
  const [busy, setBusy] = React.useState(false);
  const { bookmarked, toggling, toggle: toggleBookmark } = useBookmark(profile?.id, meId);

  const rel = useMemo(() => profile?.rel || { status: null, pending_side: null }, [profile?.rel]);
  const rawStatus = rel?.status ?? null;
  const side = rel?.pending_side ?? null;
  // Treat 'removed' and 'declined' as no active connection
  const status = (rawStatus === 'removed' || rawStatus === 'declined') ? null : rawStatus;

  const displayName = useMemo(() => {
    const fn = (profile.full_name || '').trim();
    if (fn) return toTitleCase(fn);
    const first = (profile.first_name || '').trim();
    const last = (profile.last_name || '').trim();
    const combined = `${first} ${last}`.trim();
    return combined ? toTitleCase(combined) : 'Alumni';
  }, [profile.full_name, profile.first_name, profile.last_name]);

  const initials = getInitials(displayName);

  // Single solid ink for all initials avatars — clean premium look
  const accentColor = AVATAR_BG;
  const accentBar = ACCENT_BAR_COLOR;

  const company = profile.company_name ?? profile.current_company ?? profile.company ?? null;
  const position = profile.current_job_title ?? profile.current_title ?? profile.job_title ?? null;
  const batch = profile.graduation_year ?? profile.expected_graduation_year ?? profile.batch_year ?? profile.batch ?? null;
  const locationText = profile.location
    || [profile.location_city, profile.location_country].filter(Boolean).join(', ')
    || null;
  const degreeLabel = profile.degree_program || profile.degree || null;
  const departmentLabel = profile.department || profile.degree_department || null;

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

  const batchLabel = batch ? `BATCH ${batch}` : null;

  // Determine connection state — brand pill colors
  const stateInfo = useMemo(() => {
    if (['accepted', 'connected'].includes(status)) {
      return {
        key: 'connected',
        label: 'Connected',
        pillStyle: { background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' },
        explanation: 'Connection accepted. Messaging is enabled, while contact details stay permission-gated.',
      };
    }
    if (status === 'pending' && side === 'sent') {
      return {
        key: 'request',
        label: 'Request sent',
        pillStyle: { background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' },
        explanation: 'Outgoing request waiting for response. Messaging is not enabled yet.',
      };
    }
    if (status === 'pending' && side === 'received') {
      return {
        key: 'incoming',
        label: 'Incoming request',
        pillStyle: { background: 'var(--fc-primary)', color: 'var(--fc-text-on-primary)' },
        explanation: 'This alumnus has requested to connect. Review before accepting.',
      };
    }
    return {
      key: 'open',
      label: 'Open to connect',
      pillStyle: { background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' },
      explanation: 'No active relationship. Connect is the primary action.',
    };
  }, [status, side]);

  const safeRun = async (fn) => {
    try {
      setBusy(true);
      await fn();
    } finally {
      setBusy(false);
      onChanged?.();
    }
  };

  const handleConnect = () => safeRun(async () => {
    await idempotentConnect(meId, profile.id, rel);
  });
  const handleCancel = () => safeRun(async () => {
    await cancelPending(meId, profile.id);
  });
  const handleAccept = () => safeRun(async () => {
    await acceptPending(meId, profile.id);
  });
  const handleDecline = () => safeRun(async () => {
    await declinePending(meId, profile.id);
  });
  const handleMessage = () => navigate(`/messages?peer=${profile.id}`);
  const handleViewProfile = () => {
    logProfileView(profile.id, 'penpot_card');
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

  // Actions based on state
  let actions = null;
  if (stateInfo.key === 'connected') {
    actions = (
      <>
        <button
          type="button"
          onClick={handleMessage}
          disabled={busy}
          style={{ background: "var(--fc-primary)", color: 'var(--fc-text-on-primary)', borderRadius: "var(--fc-radius-button)", boxShadow: "var(--fc-shadow-button)" }} className="flex-1 px-4 py-2.5 text-sm font-semibold transition-all active:scale-[0.98] disabled:opacity-50"
          data-testid="card-action-message"
        >
          Message
        </button>
        <button
          type="button"
          onClick={handleViewProfile}
          style={{ background: "var(--fc-surface)", color: "var(--fc-text-heading)", border: "1px solid var(--fc-border)", borderRadius: "var(--fc-radius-button)" }} className="px-4 py-2.5 text-sm font-semibold transition-all hover:bg-slate-50 active:scale-[0.98]"
          data-testid="card-action-view"
        >
          View profile
        </button>
      </>
    );
  } else if (stateInfo.key === 'request') {
    actions = (
      <>
        <button
          type="button"
          onClick={handleCancel}
          disabled={busy}
          style={{ background: "var(--fc-primary)", color: 'var(--fc-text-on-primary)', borderRadius: "var(--fc-radius-button)", boxShadow: "var(--fc-shadow-button)" }} className="flex-1 px-4 py-2.5 text-sm font-semibold transition-all active:scale-[0.98] disabled:opacity-50"
          data-testid="card-action-cancel"
        >
          Cancel
        </button>
        <button
          type="button"
          onClick={handleViewProfile}
          style={{ background: "var(--fc-surface)", color: "var(--fc-text-heading)", border: "1px solid var(--fc-border)", borderRadius: "var(--fc-radius-button)" }} className="px-4 py-2.5 text-sm font-semibold transition-all hover:bg-slate-50 active:scale-[0.98]"
          data-testid="card-action-view"
        >
          View profile
        </button>
      </>
    );
  } else if (stateInfo.key === 'incoming') {
    actions = (
      <>
        <button
          type="button"
          onClick={handleAccept}
          disabled={busy}
          style={{ background: "var(--fc-primary)", color: 'var(--fc-text-on-primary)', borderRadius: "var(--fc-radius-button)", boxShadow: "var(--fc-shadow-button)" }} className="flex-1 px-4 py-2.5 text-sm font-semibold transition-all active:scale-[0.98] disabled:opacity-50"
          data-testid="card-action-accept"
        >
          Accept
        </button>
        <button
          type="button"
          onClick={handleDecline}
          disabled={busy}
          style={{ background: "var(--fc-surface)", color: "var(--fc-text-heading)", border: "1px solid var(--fc-border)", borderRadius: "var(--fc-radius-button)" }}
          className="px-4 py-2.5 text-sm font-semibold transition-all hover:bg-slate-50 active:scale-[0.98] disabled:opacity-50"
          data-testid="card-action-decline"
        >
          Decline
        </button>
      </>
    );
  } else {
    // Open to connect
    actions = (
      <>
        <button
          type="button"
          onClick={isFullyApproved ? handleConnect : undefined}
          disabled={busy || !isFullyApproved}
          style={{ background: "var(--fc-primary)", color: 'var(--fc-text-on-primary)', borderRadius: "var(--fc-radius-button)", boxShadow: "var(--fc-shadow-button)" }}
          className="flex-1 px-4 py-2.5 text-sm font-semibold transition-all active:scale-[0.98] disabled:opacity-50 disabled:cursor-not-allowed"
          data-testid="card-action-connect"
        >
          {isFullyApproved ? 'Connect' : approvalStatus === 'pending' ? 'Pending approval' : 'Cannot connect'}
        </button>
        <button
          type="button"
          onClick={handleViewProfile}
          style={{ background: "var(--fc-surface)", color: "var(--fc-text-heading)", border: "1px solid var(--fc-border)", borderRadius: "var(--fc-radius-button)" }} className="px-4 py-2.5 text-sm font-semibold transition-all hover:bg-slate-50 active:scale-[0.98]"
          data-testid="card-action-view"
        >
          View profile
        </button>
      </>
    );
  }

  const chipCls = 'chip rounded-full px-3 py-1.5 text-xs font-medium text-center truncate';

  // Build chip list — brand pill colors
  const chips = [];
  if (degreeLabel) chips.push({ key: 'degree', label: degreeLabel, style: { background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' } });
  if (departmentLabel) chips.push({ key: 'dept', label: departmentLabel, style: { background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' } });
  if (position) chips.push({ key: 'role', label: position, style: { background: 'var(--fc-lavender-bg)', color: 'var(--fc-primary-text)' } });
  if (company) chips.push({ key: 'company', label: company, style: { background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' } });

  return (
    <article
      style={{
        background: 'var(--fc-surface)',
        border: '1px solid var(--fc-border)',
        borderRadius: 'var(--fc-radius-card)',
        boxShadow: 'var(--fc-shadow-card)',
      }}
      className="group overflow-hidden transition-all duration-200 hover:-translate-y-0.5"
      onMouseEnter={(e) => { e.currentTarget.style.boxShadow = 'var(--fc-shadow-elevated)'; e.currentTarget.style.borderColor = 'var(--fc-text-light)'; }}
      onMouseLeave={(e) => { e.currentTarget.style.boxShadow = 'var(--fc-shadow-card)'; e.currentTarget.style.borderColor = 'var(--fc-border)'; }}
      data-testid="directory-card"
      data-state={stateInfo.key}
    >
      {/* Thin colored top accent line — ocean blue */}
      <div style={{ height: '4px', backgroundColor: accentBar }} className="transition-opacity group-hover:opacity-80" />

      <div className="p-6">
        {/* Header: avatar + name + batch */}
        <div className="flex items-start gap-3.5">
          {avatarUrl ? (
            <Avatar
              src={avatarUrl}
              alt={`${displayName} profile photo`}
              size={52}
              version={profile?.updated_at}
              loading="lazy"
              className="flex-shrink-0"
            />
          ) : (
            <div
              style={{
                width: '52px',
                height: '52px',
                borderRadius: 'var(--fc-radius-avatar)',
                backgroundColor: accentColor,
                color: 'var(--fc-text-on-primary)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontSize: '18px',
                fontWeight: '700',
                lineHeight: '1',
                boxShadow: '0 4px 8px rgba(15, 23, 42, 0.12)',
                flexShrink: '0',
              }}
              aria-hidden="true"
            >
              {initials}
            </div>
          )}
          <div className="min-w-0 flex-1">
            <div className="flex flex-wrap items-center gap-2">
              <h3 className="truncate text-base font-bold tracking-tight" style={{ color: 'var(--fc-text-heading)' }} title={displayName}>
                {displayName}
                {isMentor && (
                  <span className="ml-1.5 text-xs font-semibold" style={{ color: 'var(--fc-primary)' }}>
                    · Mentor
                  </span>
                )}
              </h3>
              {profile.is_verified && (
                <span style={{ background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' }} className="inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-[11px] font-semibold">
                  <CheckBadgeIcon className="h-3.5 w-3.5" aria-hidden="true" />
                  Verified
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
            {(position || company) && (
              <p className="mt-0.5 text-sm truncate" style={{ color: 'var(--fc-text-body)' }} title={position && company ? `${position} at ${company}` : position || company}>
                {position && company ? `${position} at ${company}` : position || company}
              </p>
            )}
            {batchLabel && (
              <p className="mt-0.5 text-xs font-medium uppercase tracking-[0.12em]" style={{ color: 'var(--fc-text-muted)' }}>
                {batchLabel}{locationText ? ` · ${locationText}` : ''}
              </p>
            )}
          </div>
        </div>

        {/* Chip grid — degree, dept, role, company */}
        {chips.length > 0 && (
          <div className="mt-4 flex flex-wrap gap-1.5">
            {chips.map((chip) => (
              <span
                key={chip.key}
                className={chipCls}
                style={chip.style}
                title={chip.label}
              >
                {chip.label}
              </span>
            ))}
          </div>
        )}

        {/* Skills chips — 2-5 skills if available */}
        {skills.length > 0 && (
          <div className="mt-2 flex flex-wrap gap-1.5">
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

        {/* Explanation */}
        <div className="mt-3 space-y-1.5 text-sm" style={{ color: 'var(--fc-text-body)' }}>
          <p className="leading-5 text-xs" style={{ color: 'var(--fc-text-muted)' }}>{stateInfo.explanation}</p>
        </div>

        {/* State pill */}
        <div className="mt-4 flex flex-wrap items-center gap-2">
          <span style={stateInfo.pillStyle} className="rounded-full px-3 py-1.5 text-xs font-semibold" data-testid="card-state-pill">
            {stateInfo.label}
          </span>
          {isMentor && (
            <span style={{ background: 'var(--fc-lavender-bg)', color: 'var(--fc-primary-text)' }} className="rounded-full px-3 py-1.5 text-xs font-semibold">
              Mentor
            </span>
          )}
        </div>

        {/* Actions */}
        <div className="mt-5 flex gap-2">
          {actions}
        </div>
      </div>
    </article>
  );
}

PenpotDirectoryCard.propTypes = {
  meId: PropTypes.string,
  profile: PropTypes.object.isRequired,
  avatarUrl: PropTypes.string,
  onChanged: PropTypes.func,
};

export default memo(PenpotDirectoryCard);
