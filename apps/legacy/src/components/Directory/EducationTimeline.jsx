import React from 'react';
import PropTypes from 'prop-types';
import { AcademicCapIcon } from '@heroicons/react/24/outline';

/**
 * EducationTimeline — vertical timeline view for education entries.
 * Matches the visual style of ExperienceTimeline for consistency.
 */
export default function EducationTimeline({ education, fallback }) {
  const hasList = Array.isArray(education) && education.length > 0;

  if (!hasList && !fallback) {
    return (
      <p style={{ color: 'var(--fc-text-muted)' }}>No education information available.</p>
    );
  }

  if (!hasList && fallback) {
    return (
      <div className="flex items-start space-x-4">
        <div
          className="w-10 h-10 flex items-center justify-center flex-shrink-0"
          style={{
            background: 'var(--fc-gray-pill)',
            borderRadius: 'var(--fc-radius-button)',
          }}
        >
          <AcademicCapIcon className="w-5 h-5" style={{ color: 'var(--fc-text-muted)' }} aria-hidden="true" />
        </div>
        <div className="flex-1">
          <h3 className="font-semibold" style={{ color: 'var(--fc-text-heading)' }}>
            {fallback.degreeLabel || (fallback.degreeCode ? String(fallback.degreeCode).toUpperCase() : 'Not specified')}
          </h3>
          <p className="font-medium" style={{ color: 'var(--fc-text-body)' }}>
            {fallback.departmentLabel || ''}
          </p>
          <p className="text-sm" style={{ color: 'var(--fc-text-muted)' }}>
            {fallback.graduationYear ? `Batch ${fallback.graduationYear}` : ''}
          </p>
        </div>
      </div>
    );
  }

  return (
    <ol className="relative space-y-4 list-none p-0 m-0" aria-label="Education history">
      {/* Vertical connecting line */}
      <div
        className="absolute left-5 top-3 bottom-3 w-px"
        style={{ background: 'var(--fc-divider)' }}
        aria-hidden="true"
      />
      {education.map((edu, index) => {
        const hasYear = !!edu.year;
        const hasGrade = !!edu.grade;
        let metaLine = '';
        if (hasYear && hasGrade) {
          metaLine = `${edu.year} · ${edu.grade}`;
        } else if (hasYear) {
          metaLine = `Class of ${edu.year}`;
        } else if (hasGrade) {
          metaLine = String(edu.grade);
        }
        const deptLine = edu.institution || edu.department || null;
        return (
          <li key={index} className="relative flex items-start space-x-4 pl-0">
            <div
              className="relative z-10 w-10 h-10 flex items-center justify-center flex-shrink-0"
              style={{
                background: 'var(--fc-gray-pill)',
                borderRadius: 'var(--fc-radius-button)',
              }}
            >
              <AcademicCapIcon className="w-5 h-5" style={{ color: 'var(--fc-text-muted)' }} aria-hidden="true" />
            </div>
            <div className="flex-1 pt-0.5">
              {edu.degree && (
                <h3 className="font-semibold" style={{ color: 'var(--fc-text-heading)' }}>
                  {edu.degree}
                  {edu.is_primary && (
                    <span
                      className="ml-2 inline-flex items-center px-2 py-0.5 text-[10px] font-semibold uppercase tracking-wide rounded-full"
                      style={{ background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' }}
                    >
                      Primary
                    </span>
                  )}
                </h3>
              )}
              {deptLine && (
                <p className="font-medium" style={{ color: 'var(--fc-text-body)' }}>{deptLine}</p>
              )}
              {metaLine && (
                <p className="text-sm mt-0.5" style={{ color: 'var(--fc-text-muted)' }}>{metaLine}</p>
              )}
            </div>
          </li>
        );
      })}
    </ol>
  );
}

EducationTimeline.propTypes = {
  education: PropTypes.array,
  fallback: PropTypes.shape({
    degreeLabel: PropTypes.string,
    degreeCode: PropTypes.string,
    departmentLabel: PropTypes.string,
    graduationYear: PropTypes.oneOfType([PropTypes.string, PropTypes.number]),
  }),
};

EducationTimeline.defaultProps = {
  education: [],
  fallback: null,
};
