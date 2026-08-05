import React from 'react';
import PropTypes from 'prop-types';

/**
 * MatchBadge — Color-coded match reason badge
 * Used in job cards, mentor cards, event cards.
 *
 * Design spec from @CopyClarityAuditor + @DashboardIntelligence:
 * - 3 colors only: green (weight 3), blue (weight 2), gray (weight 1)
 * - Short labels: "CSE" not "Department match: Computer Science"
 * - Pill-shaped, max 3 visible + "See N more"
 */

const WEIGHT_COLORS = {
  3: { bg: '#f1f5f9', color: '#334155', border: '#e2e8f0' },   // green
  2: { bg: '#e2e8f0', color: '#475569', border: '#cbd5e1' },   // blue
  1: { bg: '#f3f4f6', color: '#4b5563', border: '#e5e7eb' },   // gray
};

// Map field names to short labels
const FIELD_SHORT_LABELS = {
  department: (label) => {
    // "Department match: Computer Science" → "CSE" or just the dept name
    const match = label.match(/Department match:\s*(.+)/i);
    if (match) {
      const dept = match[1].trim();
      // Common abbreviations
      const abbrevs = {
        'computer science': 'CSE',
        'computer science engineering': 'CSE',
        'electronics and communication': 'ECE',
        'electronics & communication': 'ECE',
        'electrical engineering': 'EE',
        'mechanical engineering': 'MECH',
        'civil engineering': 'CIVIL',
        'information technology': 'IT',
        'information science': 'ISE',
      };
      return abbrevs[dept.toLowerCase()] || dept;
    }
    return label;
  },
  industry: (label) => {
    // "Industry match: IT" → "IT industry"
    const match = label.match(/Industry match:\s*(.+)/i);
    return match ? match[1].trim() : label;
  },
  location: (label) => {
    // "Location match: Bangalore" → "Bangalore"
    const match = label.match(/Location match:\s*(.+)/i);
    return match ? match[1].trim() : label;
  },
  experience: () => 'Experience match',
  skills: (label) => label, // Already short from RPC
};

// Determine weight from field name
const FIELD_WEIGHTS = {
  department: 3,
  industry: 2,
  skills: 2,
  location: 1,
  experience: 1,
};

function shortenLabel(reason) {
  if (!reason) return '';
  const label = typeof reason === 'string' ? reason : reason.label || '';
  const field = typeof reason === 'object' ? reason.field : '';

  if (field && FIELD_SHORT_LABELS[field]) {
    return FIELD_SHORT_LABELS[field](label);
  }

  // Try to match by keyword in label
  for (const [fieldKey, fn] of Object.entries(FIELD_SHORT_LABELS)) {
    if (label.toLowerCase().includes(fieldKey)) {
      return fn(label);
    }
  }

  return label;
}

export default function MatchBadge({ reason, maxBadges = 3 }) {
  const reasons = Array.isArray(reason) ? reason : [reason];
  const visible = reasons.slice(0, maxBadges);
  const remaining = reasons.length - maxBadges;

  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', gap: '4px', alignItems: 'center' }}>
      {visible.map((r, i) => {
        const field = typeof r === 'object' ? r.field : '';
        const weight = FIELD_WEIGHTS[field] || 1;
        const colors = WEIGHT_COLORS[weight] || WEIGHT_COLORS[1];
        const shortLabel = shortenLabel(r);

        return (
          <span
            key={i}
            title={typeof r === 'object' ? r.label : r}
            style={{
              display: 'inline-flex',
              alignItems: 'center',
              padding: '2px 8px',
              fontSize: '11px',
              fontWeight: 600,
              borderRadius: '12px',
              background: colors.bg,
              color: colors.color,
              border: `1px solid ${colors.border}`,
              whiteSpace: 'nowrap',
            }}
          >
            {shortLabel}
          </span>
        );
      })}
      {remaining > 0 && (
        <span
          style={{
            fontSize: '11px',
            color: '#6b7280',
            fontWeight: 500,
            cursor: 'pointer',
          }}
          title={reasons.slice(maxBadges).map((r) => typeof r === 'object' ? r.label : r).join(', ')}
        >
          +{remaining} more
        </span>
      )}
    </div>
  );
}

MatchBadge.propTypes = {
  reason: PropTypes.oneOfType([
    PropTypes.string,
    PropTypes.object,
    PropTypes.array,
  ]),
  maxBadges: PropTypes.number,
};
