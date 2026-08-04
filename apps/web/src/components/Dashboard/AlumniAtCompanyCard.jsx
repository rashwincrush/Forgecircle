import React, { useState, useEffect, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { getAlumniAtCompany } from '../../api/dashboard';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';
import MatchBadge from './MatchBadge';

/**
 * Feature E2: Alumni at This Company
 * Wave 1, Feature 5 of the SQL Features Playbook
 *
 * Shows alumni who work at the same company as the current user.
 * Design specs from 20-persona council:
 * - @DashboardIntelligence: Widget on alumni dashboard
 * - @CopyClarityAuditor: "Alumni at [Company Name]" not "Alumni at This Company"
 * - @CTAActionClarityAuditor: Context-aware CTAs (Connect/View Profile)
 * - @TrustMarkerAuditor: Same dept + same batch signals
 * - @EmptyStateAuditor: "Be the first!" if no alumni at company
 */

export default function AlumniAtCompanyCard() {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const fetchAlumni = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    setError(null);
    try {
      const result = await getAlumniAtCompany(user.id);
      setData(result);
    } catch (err) {
      logger.error('[AlumniAtCompanyCard] Error:', err);
      setError(err);
      setData(null);
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    fetchAlumni();
  }, [fetchAlumni]);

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
          Alumni at your company
        </h3>
        <p style={{ fontSize: '13px', color: '#6b7280', marginBottom: '8px' }}>
          Unable to load alumni at your company right now.
        </p>
        <button
          onClick={fetchAlumni}
          aria-label="Retry loading alumni at company"
          style={{ fontSize: '13px', fontWeight: 600, color: '#2563eb', background: 'none', border: 'none', cursor: 'pointer' }}
        >
          Retry
        </button>
      </div>
    );
  }

  if (!data || !data.company) {
    return null; // User has no company set — don't show this widget
  }

  const alumni = data.items || [];
  const company = data.company;

  if (alumni.length === 0) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          Alumni at {company}
        </h3>
        <p style={{ fontSize: '13px', color: '#6b7280', marginBottom: '12px' }}>
          No alumni at {company} yet. Be the first!
        </p>
        <Link to="/profile" className="v3-btn v3-btn-outline v3-btn-sm">
          Update your company
        </Link>
      </div>
    );
  }

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '12px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
          Alumni at {company}
        </h3>
        <span style={{ fontSize: '12px', color: '#6b7280' }}>
          {data.total_count} {data.total_count === 1 ? 'alumnus' : 'alumni'}
        </span>
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: '8px' }}>
        {alumni.slice(0, 3).map((person) => {
          const reasons = [];
          if (person.same_department) reasons.push({ field: 'department', label: 'Same dept' });
          if (person.same_batch) reasons.push({ field: 'batch', label: `${person.graduation_year} batch` });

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
                  {person.current_position || person.headline || ''}
                </div>
                {reasons.length > 0 && (
                  <div style={{ marginTop: '2px' }}>
                    <MatchBadge reason={reasons} maxBadges={2} />
                  </div>
                )}
              </div>
              {person.is_connected ? (
                <span style={{ fontSize: '11px', color: '#16a34a', fontWeight: 600 }}>Connected</span>
              ) : (
                <span style={{ fontSize: '11px', color: '#2563eb', fontWeight: 600 }}>Connect →</span>
              )}
            </Link>
          );
        })}
      </div>

      {data.total_count > 3 && (
        <Link
          to="/directory?filter=company"
          style={{
            display: 'block',
            marginTop: '12px',
            fontSize: '13px',
            fontWeight: 600,
            color: '#2563eb',
            textDecoration: 'none',
          }}
        >
          See all {data.total_count} alumni at {company} →
        </Link>
      )}
    </div>
  );
}
