import React from 'react';
import PropTypes from 'prop-types';
import { GlobeAltIcon, HeartIcon } from '@heroicons/react/24/outline';

/**
 * LanguagesInterestsCard — two stacked cards for languages and interests.
 * Uses data that was already fetched from the directory view but never rendered.
 */
export default function LanguagesInterestsCard({ languages, interests }) {
  const hasLanguages = Array.isArray(languages) && languages.length > 0;
  const hasInterests = Array.isArray(interests) && interests.length > 0;

  return (
    <>
      {/* Languages */}
      <div
        data-testid="profile-languages"
        className="p-6"
        style={{
          background: 'var(--fc-surface)',
          border: '1px solid var(--fc-border)',
          borderRadius: 'var(--fc-radius-card)',
          boxShadow: 'var(--fc-shadow-card)',
        }}
      >
        <div className="flex items-center gap-2 mb-4">
          <GlobeAltIcon className="w-5 h-5" style={{ color: 'var(--fc-primary)' }} aria-hidden="true" />
          <h3 className="text-lg font-semibold" style={{ color: 'var(--fc-text-heading)' }}>
            Languages
          </h3>
        </div>
        <div className="flex flex-wrap gap-2">
          {hasLanguages ? (
            languages.map((lang, index) => (
              <span
                key={index}
                className="px-3 py-1 rounded-full text-sm font-medium"
                style={{ background: 'var(--fc-lavender-bg)', color: 'var(--fc-primary-text)' }}
              >
                {typeof lang === 'string' ? lang : lang.name || lang.label || JSON.stringify(lang)}
              </span>
            ))
          ) : (
            <p className="text-sm" style={{ color: 'var(--fc-text-muted)' }}>
              No languages listed.
            </p>
          )}
        </div>
      </div>

      {/* Interests */}
      <div
        data-testid="profile-interests"
        className="p-6"
        style={{
          background: 'var(--fc-surface)',
          border: '1px solid var(--fc-border)',
          borderRadius: 'var(--fc-radius-card)',
          boxShadow: 'var(--fc-shadow-card)',
        }}
      >
        <div className="flex items-center gap-2 mb-4">
          <HeartIcon className="w-5 h-5" style={{ color: 'var(--fc-accent-teal)' }} aria-hidden="true" />
          <h3 className="text-lg font-semibold" style={{ color: 'var(--fc-text-heading)' }}>
            Interests
          </h3>
        </div>
        <div className="flex flex-wrap gap-2">
          {hasInterests ? (
            interests.map((interest, index) => (
              <span
                key={index}
                className="px-3 py-1 rounded-full text-sm font-medium"
                style={{ background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' }}
              >
                {typeof interest === 'string' ? interest : interest.name || interest.label || JSON.stringify(interest)}
              </span>
            ))
          ) : (
            <p className="text-sm" style={{ color: 'var(--fc-text-muted)' }}>
              No interests listed.
            </p>
          )}
        </div>
      </div>
    </>
  );
}

LanguagesInterestsCard.propTypes = {
  languages: PropTypes.array,
  interests: PropTypes.array,
};

LanguagesInterestsCard.defaultProps = {
  languages: [],
  interests: [],
};
