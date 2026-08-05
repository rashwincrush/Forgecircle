import React, { useState, useEffect, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { getPeopleYouMayKnow } from '../../api/dashboard';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';
import MatchBadge from './MatchBadge';

/**
 * Feature K2: People You May Know
 * Wave 1, Feature 6 of the SQL Features Playbook
 *
 * Suggests alumni the user may know based on department, batch, skills, location.
 * Design specs from 20-persona council:
 * - @CTAActionClarityAuditor: Context-aware CTAs (Connect/View Profile based on signals)
 * - @TrustMarkerAuditor: Multi-layer trust signals (dept + batch + shared skills)
 * - @UXFrictionHunter: Min 2 connection signals — never suggest strangers
 * - @EmotionalComfort: "Your network is growing!" not "You have no connections"
 */

export default function PeopleYouMayKnowCard() {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const fetchSuggestions = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    setError(null);
    try {
      const result = await getPeopleYouMayKnow(user.id);
      setData(result);
    } catch (err) {
      logger.error('[PeopleYouMayKnowCard] Error:', err);
      setError(err);
      setData(null);
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    fetchSuggestions();
  }, [fetchSuggestions]);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }} role="status" aria-live="polite">
        <div className="skeleton-line" style={{ width: '50%', height: '16px', marginBottom: '12px' }} aria-hidden="true" />
        <div className="skeleton-line" style={{ width: '100%', height: '40px' }} aria-hidden="true" />
        <div className="skeleton-line" style={{ width: '100%', height: '40px' }} aria-hidden="true" />
      </div>
    );
  }

  if (error) {
    return (
      <div className="v3-card" style={{ padding: '20px' }} role="alert">
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          People you may know
        </h3>
        <p style={{ fontSize: '13px', color: '#6b7280', marginBottom: '8px' }}>
          Unable to load suggestions right now.
        </p>
        <button
          onClick={fetchSuggestions}
          aria-label="Retry loading people you may know"
          style={{ fontSize: '13px', fontWeight: 600, color: '#475569', background: 'none', border: 'none', cursor: 'pointer' }}
        >
          Retry
        </button>
      </div>
    );
  }

  const suggestions = data?.items || [];

  if (suggestions.length === 0) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          People you may know
        </h3>
        <p style={{ fontSize: '13px', color: '#6b7280', marginBottom: '12px' }}>
          No new suggestions right now. Add more to your profile to help us find your network.
        </p>
        <Link to="/profile" className="v3-btn v3-btn-outline v3-btn-sm">
          Complete Profile
        </Link>
      </div>
    );
  }

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '12px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
          People you may know
        </h3>
        <span style={{ fontSize: '12px', color: '#6b7280' }}>
          {suggestions.length} suggestions
        </span>
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: '8px' }}>
        {suggestions.slice(0, 3).map((person) => {
          const reasons = person.match_reasons || [];
          const hasStrongMatch = person.connection_score >= 5;

          return (
            <Link
              key={person.id}
              to={`/profile/${person.id}`}
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: '12px',
                padding: '10px 12px',
                borderRadius: '8px',
                border: '1px solid #e5e7eb',
                textDecoration: 'none',
                color: 'inherit',
                transition: 'background 0.15s',
              }}
              onMouseEnter={(e) => { e.currentTarget.style.background = '#f9fafb'; }}
              onMouseLeave={(e) => { e.currentTarget.style.background = '#ffffff'; }}
            >
              {person.avatar_url ? (
                <img
                  src={person.avatar_url}
                  alt={person.full_name}
                  style={{ width: '36px', height: '36px', borderRadius: '50%', objectFit: 'cover', flexShrink: 0 }}
                />
              ) : (
                <div
                  role="img"
                  aria-label={`${person.full_name || 'Alumni'} avatar`}
                  style={{
                  width: '36px', height: '36px', borderRadius: '50%',
                  background: '#e5e7eb', display: 'flex', alignItems: 'center',
                  justifyContent: 'center', fontSize: '14px', fontWeight: 600, color: '#6b7280',
                  flexShrink: 0,
                }}>
                  {(person.full_name || '?').charAt(0)}
                </div>
              )}
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ fontSize: '14px', fontWeight: 600, color: '#111827', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                  {person.full_name || 'Alumni'}
                </div>
                <div style={{ fontSize: '12px', color: '#6b7280', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                  {person.current_position || person.headline || person.role || ''}
                </div>
                {reasons.length > 0 && (
                  <div style={{ marginTop: '2px' }}>
                    <MatchBadge reason={reasons} maxBadges={2} />
                  </div>
                )}
              </div>
              {person.is_pending ? (
                <span style={{ fontSize: '11px', color: '#6b7280', fontWeight: 600 }}>Request Sent</span>
              ) : hasStrongMatch ? (
                <span style={{
                  fontSize: '11px', fontWeight: 600, color: '#ffffff',
                  background: '#475569', padding: '4px 10px', borderRadius: '12px',
                }}>
                  Connect
                </span>
              ) : (
                <span style={{ fontSize: '11px', color: '#475569', fontWeight: 600 }}>View →</span>
              )}
            </Link>
          );
        })}
      </div>

      <Link
        to="/directory"
        style={{
          display: 'block',
          marginTop: '12px',
          fontSize: '13px',
          fontWeight: 600,
          color: '#475569',
          textDecoration: 'none',
        }}
      >
        Browse all alumni →
      </Link>
    </div>
  );
}
