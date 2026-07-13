import React from 'react';
import PropTypes from 'prop-types';
import { BriefcaseIcon } from '@heroicons/react/24/outline';

/**
 * ExperienceTimeline — vertical timeline view for work experience entries.
 * Replaces the flat list with a LinkedIn-style timeline with a connecting line.
 */
export default function ExperienceTimeline({ experience, experienceText }) {
  const hasStructured = Array.isArray(experience) && experience.length > 0;
  const hasText = experienceText && experienceText.trim();

  if (!hasStructured && !hasText) {
    return (
      <p style={{ color: 'var(--fc-text-muted)' }}>No experience information available.</p>
    );
  }

  if (!hasStructured && hasText) {
    return (
      <p className="whitespace-pre-wrap leading-relaxed" style={{ color: 'var(--fc-text-body)' }}>
        {experienceText}
      </p>
    );
  }

  return (
    <ol className="relative space-y-6 list-none p-0 m-0" aria-label="Work experience timeline">
      {/* Vertical connecting line */}
      <div
        className="absolute left-5 top-3 bottom-3 w-px"
        style={{ background: 'var(--fc-divider)' }}
        aria-hidden="true"
      />
      {experience.map((exp, index) => {
        const metaParts = [exp.duration, exp.location].filter(Boolean);
        const metaLine = metaParts.join(' · ');
        return (
          <li key={index} className="relative flex items-start space-x-4 pl-0">
            <div
              className="relative z-10 w-10 h-10 flex items-center justify-center flex-shrink-0"
              style={{
                background: 'var(--fc-primary)',
                borderRadius: 'var(--fc-radius-button)',
                boxShadow: 'var(--fc-shadow-button)',
              }}
            >
              <BriefcaseIcon className="w-5 h-5 text-white" aria-hidden="true" />
            </div>
            <div className="flex-1 pt-0.5">
              <h3 className="font-semibold" style={{ color: 'var(--fc-text-heading)' }}>
                {exp.position}
              </h3>
              {exp.company && (
                <p className="font-medium" style={{ color: 'var(--fc-primary)' }}>
                  {exp.company}
                </p>
              )}
              {metaLine && (
                <p className="text-sm mt-0.5" style={{ color: 'var(--fc-text-muted)' }}>
                  {metaLine}
                </p>
              )}
              {exp.description && (
                <p className="mt-2 leading-relaxed" style={{ color: 'var(--fc-text-body)' }}>
                  {exp.description}
                </p>
              )}
            </div>
          </li>
        );
      })}
    </ol>
  );
}

ExperienceTimeline.propTypes = {
  experience: PropTypes.array,
  experienceText: PropTypes.string,
};

ExperienceTimeline.defaultProps = {
  experience: [],
  experienceText: '',
};
