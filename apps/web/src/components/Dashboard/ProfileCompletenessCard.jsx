import React, { useState, useEffect, useCallback } from 'react';
import PropTypes from 'prop-types';
import { getProfileCompletenessScore } from '../../api/dashboard';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';

/**
 * Feature J1: Profile Completeness Score
 * Wave 1, Feature 1 of the SQL Features Playbook
 *
 * Shows a weighted profile completeness score (0-100) with
 * actionable improvement suggestions.
 *
 * Design specs from 20-persona council:
 * - @DashboardIntelligence: Progress ring with color gradient
 * - @CopyClarityAuditor: "Profile Strength" not "Profile Completeness Score"
 * - @EmotionalComfort: Growth framing, never judgmental
 * - @UXFrictionHunter: Actionable improvement list inline
 * - @FirstTimeUserJourney: Progressive empty state with preview
 * - @MobilePWAReality: Responsive layout
 */

const TIERS = [
  { min: 90, label: 'Excellent',  color: '#475569', bg: '#f1f5f9', border: '#e2e8f0' },
  { min: 70, label: 'Strong',     color: '#475569', bg: '#f1f5f9', border: '#cbd5e1' },
  { min: 40, label: 'Developing', color: '#475569', bg: '#f8fafc', border: '#e2e8f0' },
  { min: 0,  label: 'Getting started', color: '#475569', bg: '#f1f5f9', border: '#e2e8f0' },
];

function getTier(score) {
  return TIERS.find((t) => score >= t.min) || TIERS[TIERS.length - 1];
}

export default function ProfileCompletenessCard({ onNavigateToProfile }) {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [showSuggestions, setShowSuggestions] = useState(false);

  const fetchScore = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    setError(null);
    try {
      const result = await getProfileCompletenessScore(user.id);
      setData(result);
    } catch (err) {
      logger.error('[ProfileCompletenessCard] Error fetching score:', err);
      setError(err);
      setData(null);
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    fetchScore();
  }, [fetchScore]);

  if (loading) {
    return (
      <div className="v3-card profile-strength-card" style={{ padding: '20px' }} role="status" aria-live="polite">
        <div className="profile-strength-skeleton">
          <div className="profile-strength-ring-skeleton" aria-hidden="true" />
          <div className="profile-strength-text-skeleton">
            <div className="skeleton-line" style={{ width: '60%', height: '16px' }} aria-hidden="true" />
            <div className="skeleton-line" style={{ width: '40%', height: '12px' }} aria-hidden="true" />
          </div>
        </div>
      </div>
    );
  }

  if (error || !data) {
    return (
      <div className="v3-card profile-strength-card" style={{ padding: '20px' }} role="alert">
        <h3 className="profile-strength-title" style={{ margin: '0 0 4px', fontSize: '16px', fontWeight: 700, color: '#111827' }}>
          Profile Strength
        </h3>
        <p style={{ fontSize: '13px', color: '#6b7280', marginBottom: '8px' }}>
          Unable to load profile score right now.
        </p>
        <button
          onClick={fetchScore}
          aria-label="Retry loading profile completeness score"
          style={{ fontSize: '13px', fontWeight: 600, color: '#475569', background: 'none', border: 'none', cursor: 'pointer' }}
        >
          Retry
        </button>
      </div>
    );
  }

  const score = data.score || 0;
  const tier = getTier(score);
  const suggestions = data.suggestions || [];
  const topSuggestions = suggestions.slice(0, 3);
  const remainingPoints = suggestions.reduce((sum, s) => sum + (s.points || 0), 0);

  // SVG ring parameters
  const ringSize = 80;
  const strokeWidth = 8;
  const radius = (ringSize - strokeWidth) / 2;
  const circumference = 2 * Math.PI * radius;
  const strokeDashoffset = circumference - (score / 100) * circumference;

  return (
    <div
      className="v3-card profile-strength-card"
      style={{
        padding: '20px',
        border: `1px solid ${tier.border}`,
        background: tier.bg,
      }}
    >
      {/* Header: Ring + Score */}
      <div className="profile-strength-header">
        <div className="profile-strength-ring" style={{ position: 'relative', width: ringSize, height: ringSize }}>
          <svg width={ringSize} height={ringSize} style={{ transform: 'rotate(-90deg)' }}>
            <circle
              cx={ringSize / 2}
              cy={ringSize / 2}
              r={radius}
              fill="none"
              stroke="#e5e7eb"
              strokeWidth={strokeWidth}
            />
            <circle
              cx={ringSize / 2}
              cy={ringSize / 2}
              r={radius}
              fill="none"
              stroke={tier.color}
              strokeWidth={strokeWidth}
              strokeDasharray={circumference}
              strokeDashoffset={strokeDashoffset}
              strokeLinecap="round"
              style={{ transition: 'stroke-dashoffset 0.8s ease-out' }}
            />
          </svg>
          <span
            className="profile-strength-score"
            style={{
              position: 'absolute',
              top: '50%',
              left: '50%',
              transform: 'translate(-50%, -50%)',
              fontSize: '20px',
              fontWeight: 800,
              color: tier.color,
            }}
          >
            {score}
          </span>
        </div>

        <div className="profile-strength-info">
          <h3 className="profile-strength-title" style={{ margin: 0, fontSize: '16px', fontWeight: 700, color: '#111827' }}>
            Profile Strength
          </h3>
          <p className="profile-strength-tier" style={{ margin: '2px 0 0', fontSize: '13px', color: tier.color, fontWeight: 600 }}>
            {tier.label}
          </p>
          {score < 100 && remainingPoints > 0 && (
            <p className="profile-strength-hint" style={{ margin: '4px 0 0', fontSize: '12px', color: '#6b7280' }}>
              {remainingPoints} pts to 100%
            </p>
          )}
          {score >= 90 && (
            <p className="profile-strength-hint" style={{ margin: '4px 0 0', fontSize: '12px', color: '#6b7280' }}>
              Stronger profiles get 3x more job matches
            </p>
          )}
        </div>
      </div>

      {/* Suggestions section */}
      {topSuggestions.length > 0 && (
        <div className="profile-strength-suggestions" style={{ marginTop: '16px' }}>
          <button
            className="profile-strength-toggle"
            onClick={() => setShowSuggestions(!showSuggestions)}
            style={{
              background: 'none',
              border: 'none',
              cursor: 'pointer',
              fontSize: '13px',
              fontWeight: 600,
              color: tier.color,
              padding: 0,
              display: 'flex',
              alignItems: 'center',
              gap: '4px',
            }}
          >
            {showSuggestions ? '▼' : '▶'} Boost your profile ({remainingPoints} pts available)
          </button>

          {showSuggestions && (
            <div className="profile-strength-list" style={{ marginTop: '8px', display: 'flex', flexDirection: 'column', gap: '6px' }}>
              {topSuggestions.map((s, i) => (
                <button
                  key={i}
                  className="profile-strength-suggestion-item"
                  onClick={() => onNavigateToProfile?.(s.field)}
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                    padding: '8px 12px',
                    background: '#ffffff',
                    border: `1px solid ${tier.border}`,
                    borderRadius: '8px',
                    cursor: 'pointer',
                    fontSize: '13px',
                    transition: 'background 0.15s',
                  }}
                  onMouseEnter={(e) => { e.currentTarget.style.background = '#f9fafb'; }}
                  onMouseLeave={(e) => { e.currentTarget.style.background = '#ffffff'; }}
                >
                  <span style={{ color: '#374151', fontWeight: 500 }}>
                    {s.label}
                  </span>
                  <span style={{ color: tier.color, fontWeight: 700, fontSize: '12px' }}>
                    +{s.points} pts
                  </span>
                </button>
              ))}
            </div>
          )}
        </div>
      )}

      {/* CTA: Boost Profile */}
      {score < 80 && (
        <button
          className="profile-strength-cta"
          onClick={() => onNavigateToProfile?.('all')}
          style={{
            marginTop: '12px',
            width: '100%',
            padding: '10px 16px',
            background: tier.color,
            color: '#ffffff',
            border: 'none',
            borderRadius: '8px',
            fontSize: '14px',
            fontWeight: 600,
            cursor: 'pointer',
            transition: 'opacity 0.15s',
          }}
          onMouseEnter={(e) => { e.currentTarget.style.opacity = '0.9'; }}
          onMouseLeave={(e) => { e.currentTarget.style.opacity = '1'; }}
        >
          Boost Profile
        </button>
      )}

      {score >= 80 && (
        <button
          className="profile-strength-cta-secondary"
          onClick={() => onNavigateToProfile?.('all')}
          style={{
            marginTop: '12px',
            width: '100%',
            padding: '10px 16px',
            background: 'transparent',
            color: tier.color,
            border: `1px solid ${tier.border}`,
            borderRadius: '8px',
            fontSize: '14px',
            fontWeight: 600,
            cursor: 'pointer',
          }}
        >
          View Profile
        </button>
      )}
    </div>
  );
}

ProfileCompletenessCard.propTypes = {
  onNavigateToProfile: PropTypes.func,
};
