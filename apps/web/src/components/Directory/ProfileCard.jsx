import React from 'react';
import PropTypes from 'prop-types';
import { useAuth } from '../../contexts/AuthContext';
import Avatar from '../common/Avatar';
import { formatBatchLabel } from '../../utils/batchYear';
import {
  MapPinIcon,
  AcademicCapIcon,
  CheckBadgeIcon,
} from '@heroicons/react/24/outline';

function Chip({ icon: Icon, children }) {
  if (!children) return null;
  return (
    <span className="inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[11px]" style={{ border: '1px solid var(--fc-border)', background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' }}>
      {Icon && <Icon className="h-3.5 w-3.5" style={{ color: 'var(--fc-text-light)' }} />}
      <span className="max-w-[160px] truncate" title={typeof children === 'string' ? children : undefined}>
        {children}
      </span>
    </span>
  );
}

export default function ProfileCard({
  profile = {},
  avatarUrl,
  onView,
  onConnect,
  onMessage,
  onRemove,
}) {
  const { isAdmin } = useAuth();
  const {
    full_name,
    avatar_url,
    current_job_title,
    company_name,
    location,
    department,
    is_connected,
    request_pending,
    is_verified,
    role,
  } = profile;

  const batchYear = profile.graduation_year ?? profile.expected_graduation_year ?? profile.batch_year ?? null;

  // Resolve avatar src: prefer prop from hook, fallback to profile data, then default
  const avatarSrc = avatarUrl || avatar_url || '/default-avatar.svg';

  // eslint-disable-next-line no-unused-vars
  const jobLine = [current_job_title, company_name].filter(Boolean).join(' at ');

  return (
    <div
      data-testid="profile-card"
      className="relative flex h-full flex-col p-4 md:p-5 transition"
      style={{ border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', background: 'var(--fc-surface)', boxShadow: 'var(--fc-shadow-card)' }}
      onMouseEnter={(e) => { e.currentTarget.style.boxShadow = 'var(--fc-shadow-elevated)'; e.currentTarget.style.borderColor = 'var(--fc-text-light)'; }}
      onMouseLeave={(e) => { e.currentTarget.style.boxShadow = 'var(--fc-shadow-card)'; e.currentTarget.style.borderColor = 'var(--fc-border)'; }}
    >
      {/* subtle top accent */}
      <div className="pointer-events-none absolute inset-x-0 top-0 h-0.5 rounded-t-2xl" style={{ background: 'linear-gradient(90deg, transparent, rgba(65, 101, 225, 0.3), transparent)' }} />

      <div className="grid grid-cols-2 gap-4 h-full">
        {/* Left Side: Avatar and Details */}
        <div className="flex flex-col items-center">
          <div className="h-16 w-16 shrink-0 overflow-hidden rounded-full mb-2 flex items-center justify-center" style={{ border: '2px solid var(--fc-border)', background: 'var(--fc-gray-pill)' }}>
            <Avatar src={avatarSrc} alt={full_name || 'Profile'} size={64} />
          </div>

          <div className="text-center">
            <h3 className="line-clamp-1 text-[15px] font-semibold leading-6" style={{ color: 'var(--fc-text-heading)' }} title={full_name}>
              {full_name || ''}
            </h3>
            {is_verified && <CheckBadgeIcon className="h-4 w-4 mx-auto mt-1" style={{ color: 'var(--fc-primary)' }} title="Verified" />}
            {isAdmin && role === 'employer' && (
              <div className="mt-1">
                <span className="inline-flex items-center rounded-full px-2 py-0.5 text-[10px] font-medium" style={{ background: 'var(--fc-accent-soft)', color: 'var(--fc-accent-text)', border: '1px solid var(--fc-border)' }} title="Employer">
                  Employer
                </span>
              </div>
            )}

            {batchYear && (
              <span className="inline-block mt-2 rounded-full px-2 py-0.5 text-[11px]" style={{ border: '1px solid var(--fc-border)', background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' }}>
                {formatBatchLabel(batchYear)}
              </span>
            )}

            <div className="mt-3 space-y-1">
              {department && (
                <Chip icon={AcademicCapIcon}>{department}</Chip>
              )}
              {company_name && (
                <Chip>{company_name}</Chip>
              )}
              {current_job_title && (
                <Chip>{current_job_title}</Chip>
              )}
            </div>
          </div>
        </div>

        {/* Right Side: Actions */}
        <div className="flex flex-col justify-center items-center space-y-2">
          {is_connected ? (
            <button
              onClick={onMessage}
              style={{ background: 'var(--fc-primary)', color: '#FFFFFF', borderRadius: 'var(--fc-radius-button)', boxShadow: 'var(--fc-shadow-button)' }}
              className="w-full inline-flex items-center justify-center px-4 py-2 text-sm font-medium transition-all active:scale-[0.98]"
            >
              Message
            </button>
          ) : request_pending ? (
            <div className="w-full inline-flex items-center justify-center rounded-xl px-4 py-2 text-sm font-medium" style={{ background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' }}>
              Request Sent
            </div>
          ) : (
            <button
              onClick={onConnect}
              style={{ background: 'var(--fc-primary)', color: '#FFFFFF', borderRadius: 'var(--fc-radius-button)', boxShadow: 'var(--fc-shadow-button)' }}
              className="w-full inline-flex items-center justify-center px-4 py-2 text-sm font-medium transition-all active:scale-[0.98]"
            >
              Connect
            </button>
          )}

          <button
            onClick={onView}
            style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-button)', color: 'var(--fc-text-heading)' }}
            className="w-full inline-flex items-center justify-center px-4 py-2 text-sm font-medium transition-all hover:bg-slate-50 active:scale-[0.98]"
          >
            View Profile
          </button>
        </div>
      </div>

      {/* Chips row for location (if needed) */}
      {location && (
        <div className="mt-4 flex justify-center">
          <Chip icon={MapPinIcon}>{location}</Chip>
        </div>
      )}
    </div>
  );
}

ProfileCard.propTypes = {
  profile: PropTypes.shape({
    full_name: PropTypes.string,
    avatar_url: PropTypes.string,
    current_job_title: PropTypes.string,
    company_name: PropTypes.string,
    location: PropTypes.string,
    department: PropTypes.string,
    is_connected: PropTypes.bool,
    request_pending: PropTypes.bool,
    is_verified: PropTypes.bool,
    role: PropTypes.string,
    graduation_year: PropTypes.oneOfType([PropTypes.string, PropTypes.number]),
    expected_graduation_year: PropTypes.oneOfType([PropTypes.string, PropTypes.number]),
    batch_year: PropTypes.oneOfType([PropTypes.string, PropTypes.number]),
  }),
  avatarUrl: PropTypes.string,
  onView: PropTypes.func.isRequired,
  onConnect: PropTypes.func.isRequired,
  onMessage: PropTypes.func.isRequired,
  onRemove: PropTypes.func,
};
