import React, { useState, useEffect, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { getDrivesMatchingProfile } from '../../api/dashboard';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';
import MatchBadge from './MatchBadge';

/**
 * Feature G2: Drives Matching Your Profile
 * Wave 2, Feature 10 of the SQL Features Playbook
 *
 * Shows placement drives with eligibility scoring based on
 * department, batch, CGPA, and backlog rules.
 *
 * Design specs:
 * - @CTAActionClarityAuditor: "Eligible" / "Partially eligible" / "Not eligible"
 * - @CopyClarityAuditor: "Drives matching your profile" not "Scored Eligibility"
 * - @TrustMarkerAuditor: Show what makes you eligible (match reasons)
 * - @ErrorStateAuditor: Show what's blocking (eligibility issues)
 * - @EmptyStateAuditor: "No drives open right now" with CTA
 */

const ELIGIBILITY_TIERS = [
  { score: 4, label: 'Eligible', color: '#475569', bg: '#f1f5f9', border: '#e2e8f0' },
  { score: 2, label: 'Partially eligible', color: '#475569', bg: '#f8fafc', border: '#e2e8f0' },
  { score: 0, label: 'Not eligible', color: '#475569', bg: '#f1f5f9', border: '#e2e8f0' },
];

function getTier(score) {
  return ELIGIBILITY_TIERS.find((t) => score >= t.score) || ELIGIBILITY_TIERS[ELIGIBILITY_TIERS.length - 1];
}

export default function DrivesMatchingProfile() {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(false);

  const fetchDrives = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    setError(false);
    try {
      const result = await getDrivesMatchingProfile(user.id);
      setData(result);
    } catch (err) {
      logger.error('[DrivesMatchingProfile] Error:', err);
      setData(null);
      setError(true);
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    fetchDrives();
  }, [fetchDrives]);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <div className="skeleton-line" style={{ width: '50%', height: '16px', marginBottom: '12px' }} />
        <div className="skeleton-line" style={{ width: '100%', height: '60px' }} />
        <div className="skeleton-line" style={{ width: '100%', height: '60px' }} />
      </div>
    );
  }

  const drives = data?.items || [];

  if (error) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          Drives matching your profile
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          <div style={{ fontSize: '14px', fontWeight: 500, marginBottom: '4px' }}>
            Could not load placement drives
          </div>
          <div style={{ fontSize: '13px', marginBottom: '12px' }}>
            We couldn't fetch drive data. Please try again.
          </div>
          <button onClick={fetchDrives} style={{ fontSize: '13px', fontWeight: 600, color: '#475569', textDecoration: 'underline' }}>
            Retry
          </button>
        </div>
      </div>
    );
  }

  if (drives.length === 0) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          Drives matching your profile
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          <div style={{ fontSize: '14px', fontWeight: 500, marginBottom: '4px' }}>
            No placement drives open right now
          </div>
          <div style={{ fontSize: '13px' }}>
            Check back soon or ask your placement officer about upcoming drives.
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '12px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
          Drives matching your profile
        </h3>
        <span style={{ fontSize: '12px', color: '#6b7280' }}>
          {drives.length} drives
        </span>
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: '10px' }}>
        {drives.slice(0, 4).map((drive) => {
          const tier = getTier(drive.eligibility_score);
          const reasons = drive.match_reasons || [];
          const issues = drive.eligibility_issues || [];

          return (
            <Link
              key={drive.id}
              to={`/placement-staff/drives/${drive.id}`}
              style={{
                display: 'block',
                padding: '14px',
                borderRadius: '10px',
                border: `1px solid ${tier.border}`,
                background: tier.bg,
                textDecoration: 'none',
                color: 'inherit',
                transition: 'transform 0.15s',
              }}
              onMouseEnter={(e) => { e.currentTarget.style.transform = 'translateY(-1px)'; }}
              onMouseLeave={(e) => { e.currentTarget.style.transform = 'translateY(0)'; }}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: '6px' }}>
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ fontSize: '14px', fontWeight: 700, color: '#111827' }}>
                    {drive.title}
                  </div>
                  <div style={{ fontSize: '12px', color: '#6b7280', marginTop: '2px' }}>
                    {drive.company_name || 'Multiple companies'} · {drive.job_count} {drive.job_count === 1 ? 'job' : 'jobs'}
                    {drive.close_at && ` · Closes ${new Date(drive.close_at).toLocaleDateString()}`}
                  </div>
                </div>
                <span style={{
                  fontSize: '11px',
                  fontWeight: 700,
                  color: tier.color,
                  padding: '3px 10px',
                  borderRadius: '12px',
                  background: '#ffffff',
                  border: `1px solid ${tier.border}`,
                  whiteSpace: 'nowrap',
                  flexShrink: 0,
                }}>
                  {tier.label}
                </span>
              </div>

              {reasons.length > 0 && (
                <div style={{ marginTop: '6px' }}>
                  <MatchBadge reason={reasons} maxBadges={3} />
                </div>
              )}

              {issues.length > 0 && drive.eligibility_score < 4 && (
                <div style={{ marginTop: '6px', display: 'flex', flexDirection: 'column', gap: '2px' }}>
                  {issues.slice(0, 2).map((issue, i) => (
                    <div key={i} style={{
                      fontSize: '11px',
                      color: '#475569',
                      display: 'flex',
                      alignItems: 'center',
                      gap: '4px',
                    }}>
                      <span>⚠</span> {issue.label}
                    </div>
                  ))}
                </div>
              )}
            </Link>
          );
        })}
      </div>

      <Link
        to="/placement-staff/drives"
        style={{
          display: 'block',
          marginTop: '12px',
          fontSize: '13px',
          fontWeight: 600,
          color: '#475569',
          textDecoration: 'none',
        }}
      >
        View all drives →
      </Link>
    </div>
  );
}
