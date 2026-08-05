import React from 'react';
import PropTypes from 'prop-types';

/**
 * MatchScoreRing — Small circular progress ring for match scores (0-100)
 * Used in job cards, mentor cards, event cards across dashboards.
 *
 * Design spec from @VisualHierarchyAuditor:
 * - Color: red (0-49), yellow (50-74), blue (75-89), green (90-100)
 * - Size: 48px default, 36px compact
 */

const COLORS = [
  { min: 90, color: '#475569' }, // green
  { min: 75, color: '#475569' }, // blue
  { min: 50, color: '#475569' }, // amber
  { min: 0,  color: '#475569' }, // red
];

function getColor(score) {
  return (COLORS.find((c) => score >= c.min) || COLORS[COLORS.length - 1]).color;
}

export default function MatchScoreRing({ score, size = 48, strokeWidth = 5, showLabel = true }) {
  if (score == null || score === undefined) return null;

  const radius = (size - strokeWidth) / 2;
  const circumference = 2 * Math.PI * radius;
  const normalizedScore = Math.min(100, Math.max(0, score));
  const dashoffset = circumference - (normalizedScore / 100) * circumference;
  const color = getColor(normalizedScore);

  return (
    <div style={{ position: 'relative', width: size, height: size, flexShrink: 0 }}>
      <svg width={size} height={size} style={{ transform: 'rotate(-90deg)' }}>
        <circle
          cx={size / 2}
          cy={size / 2}
          r={radius}
          fill="none"
          stroke="#e5e7eb"
          strokeWidth={strokeWidth}
        />
        <circle
          cx={size / 2}
          cy={size / 2}
          r={radius}
          fill="none"
          stroke={color}
          strokeWidth={strokeWidth}
          strokeDasharray={circumference}
          strokeDashoffset={dashoffset}
          strokeLinecap="round"
          style={{ transition: 'stroke-dashoffset 0.6s ease-out' }}
        />
      </svg>
      {showLabel && (
        <span
          style={{
            position: 'absolute',
            top: '50%',
            left: '50%',
            transform: 'translate(-50%, -50%)',
            fontSize: size < 40 ? '10px' : '12px',
            fontWeight: 700,
            color,
          }}
        >
          {Math.round(normalizedScore)}
        </span>
      )}
    </div>
  );
}

MatchScoreRing.propTypes = {
  score: PropTypes.number,
  size: PropTypes.number,
  strokeWidth: PropTypes.number,
  showLabel: PropTypes.bool,
};
