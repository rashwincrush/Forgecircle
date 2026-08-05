import React, { useMemo } from 'react';
import PropTypes from 'prop-types';
import { sanitizeUrl } from '../../utils/sanitize';
import {
  TrophyIcon,
  BookOpenIcon,
  DocumentTextIcon,
  CheckBadgeIcon,
  ArrowTopRightOnSquareIcon,
} from '@heroicons/react/24/outline';

const CATEGORY_META = {
  award: { label: 'Awards', icon: TrophyIcon, color: 'var(--fc-primary)' },
  publication: { label: 'Publications', icon: BookOpenIcon, color: 'var(--fc-primary)' },
  patent: { label: 'Patents', icon: DocumentTextIcon, color: 'var(--fc-primary)' },
  certification: { label: 'Certifications', icon: CheckBadgeIcon, color: 'var(--fc-primary)' },
};

const CATEGORY_ORDER = ['award', 'publication', 'patent', 'certification'];

/**
 * AchievementsGrid — category-grouped grid of achievement cards.
 * Groups achievements by category (award, publication, patent, certification)
 * with category-specific icons and colors.
 */
export default function AchievementsGrid({ achievements, isLoading }) {
  const grouped = useMemo(() => {
    const map = {};
    (achievements || []).forEach((a) => {
      const cat = a.category || 'award';
      if (!map[cat]) map[cat] = [];
      map[cat].push(a);
    });
    return map;
  }, [achievements]);

  const hasAny = Object.keys(grouped).length > 0;

  if (isLoading) {
    return (
      <p className="text-sm" style={{ color: 'var(--fc-text-muted)' }}>Loading achievements...</p>
    );
  }

  if (!hasAny) {
    return (
      <div>
        <p className="text-sm" style={{ color: 'var(--fc-text-muted)' }}>No achievements added yet.</p>
        <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
          Add achievements in your profile to highlight awards, certifications, and milestones.
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      {CATEGORY_ORDER.map((catKey) => {
        const items = grouped[catKey];
        if (!items || items.length === 0) return null;
        const meta = CATEGORY_META[catKey] || CATEGORY_META.award;
        const Icon = meta.icon;

        return (
          <div key={catKey}>
            <div className="flex items-center gap-2 mb-3">
              <Icon className="w-5 h-5" style={{ color: meta.color }} aria-hidden="true" />
              <h4
                className="text-sm font-semibold uppercase tracking-wide"
                style={{ color: 'var(--fc-text-muted)', letterSpacing: 'var(--fc-tracking-label)' }}
              >
                {meta.label}
              </h4>
              <span
                className="text-xs font-medium px-2 py-0.5 rounded-full"
                style={{ background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' }}
              >
                {items.length}
              </span>
            </div>
            <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
              {items.map((achievement, index) => (
                <div
                  key={achievement.id || index}
                  className="p-4"
                  style={{
                    background: 'var(--fc-surface)',
                    border: '1px solid var(--fc-border)',
                    borderRadius: 'var(--fc-radius-button)',
                    boxShadow: 'var(--fc-shadow-card)',
                  }}
                >
                  <div className="flex items-start">
                    <div className="flex-shrink-0">
                      <Icon className="w-6 h-6" style={{ color: meta.color }} aria-hidden="true" />
                    </div>
                    <div className="ml-3 flex-1">
                      <p className="font-semibold" style={{ color: 'var(--fc-text-heading)' }}>
                        {achievement.title || achievement}
                      </p>
                      {(achievement.issuer || achievement.organization) && (
                        <p className="text-sm mt-0.5" style={{ color: 'var(--fc-text-body)' }}>
                          {achievement.issuer || achievement.organization}
                        </p>
                      )}
                      {achievement.year && (
                        <p className="text-xs mt-0.5" style={{ color: 'var(--fc-text-muted)' }}>
                          {achievement.year}
                        </p>
                      )}
                      {achievement.description && (
                        <p className="text-sm mt-2 leading-relaxed" style={{ color: 'var(--fc-text-body)' }}>
                          {achievement.description}
                        </p>
                      )}
                      {achievement.url && (() => { const { valid, url: safeUrl } = sanitizeUrl(achievement.url); return valid && safeUrl ? (
                        <a
                          href={safeUrl}
                          target="_blank"
                          rel="noopener noreferrer"
                          className="inline-flex items-center gap-1 mt-2 text-sm font-medium"
                          style={{ color: 'var(--fc-primary)' }}
                        >
                          View
                          <ArrowTopRightOnSquareIcon className="w-3.5 h-3.5" aria-hidden="true" />
                        </a>
                      ) : null; })()}
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </div>
        );
      })}
    </div>
  );
}

AchievementsGrid.propTypes = {
  achievements: PropTypes.array,
  isLoading: PropTypes.bool,
};

AchievementsGrid.defaultProps = {
  achievements: [],
  isLoading: false,
};
