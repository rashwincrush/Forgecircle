import React, { useState, useEffect, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { getCareerTrajectoryJobs } from '../../api/dashboard';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';
import MatchScoreRing from './MatchScoreRing';
import MatchBadge from './MatchBadge';
import { BriefcaseIcon } from '@heroicons/react/24/outline';

/**
 * Feature A4: Career Trajectory Jobs
 * Wave 3, Feature 14 of the SQL Features Playbook
 *
 * Shows jobs that represent the next step in an alumni career path.
 */

export default function CareerTrajectoryJobs() {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const fetchJobs = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    setError(null);
    try {
      const result = await getCareerTrajectoryJobs(user.id);
      setData(result);
    } catch (err) {
      logger.error('[CareerTrajectoryJobs] Error:', err);
      setError(err);
      setData(null);
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    fetchJobs();
  }, [fetchJobs]);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }} role="status" aria-live="polite">
        <div className="skeleton-line" style={{ width: '50%', height: '16px', marginBottom: '12px' }} aria-hidden="true" />
        <div className="skeleton-line" style={{ width: '100%', height: '50px' }} aria-hidden="true" />
        <div className="skeleton-line" style={{ width: '100%', height: '50px' }} aria-hidden="true" />
      </div>
    );
  }

  if (error) {
    return (
      <div className="v3-card" style={{ padding: '20px' }} role="alert">
        <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '8px' }}>
          <BriefcaseIcon style={{ width: '20px', height: '20px', color: '#6b7280' }} aria-hidden="true" />
          <h3 className="v3-card-title" style={{ fontSize: '16px' }}>Next step in your career</h3>
        </div>
        <p style={{ fontSize: '13px', color: '#6b7280', marginBottom: '8px' }}>Unable to load career recommendations right now.</p>
        <button
          onClick={fetchJobs}
          aria-label="Retry loading career trajectory jobs"
          style={{ fontSize: '13px', fontWeight: 600, color: '#2563eb', background: 'none', border: 'none', cursor: 'pointer' }}
        >
          Retry
        </button>
      </div>
    );
  }

  const jobs = (data?.items || []).filter((j) => j && j.trajectory_score > 0);

  if (jobs.length === 0) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '8px' }}>
          <BriefcaseIcon style={{ width: '20px', height: '20px', color: '#6b7280' }} aria-hidden="true" />
          <h3 className="v3-card-title" style={{ fontSize: '16px' }}>Next step in your career</h3>
        </div>
        <p style={{ fontSize: '13px', color: '#6b7280' }}>
          Add more skills and experience to your profile to get personalized career path recommendations.
        </p>
      </div>
    );
  }

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '12px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
          Next step in your career
        </h3>
        <Link to="/jobs" style={{ fontSize: '13px', color: '#2563eb', textDecoration: 'none', fontWeight: 600 }}>
          View all →
        </Link>
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: '8px' }}>
        {jobs.slice(0, 3).map((job) => (
          <Link
            key={job.id}
            to={`/jobs/${job.id}`}
            style={{
              display: 'flex',
              alignItems: 'center',
              gap: '12px',
              padding: '12px',
              borderRadius: '8px',
              border: '1px solid #e5e7eb',
              textDecoration: 'none',
              color: 'inherit',
              transition: 'background 0.15s',
            }}
            onMouseEnter={(e) => { e.currentTarget.style.background = '#f9fafb'; }}
            onMouseLeave={(e) => { e.currentTarget.style.background = '#ffffff'; }}
          >
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ fontSize: '14px', fontWeight: 600, color: '#111827' }}>
                {job.title}
              </div>
              <div style={{ fontSize: '12px', color: '#6b7280' }}>
                {job.company_name || 'Company'} · {job.location || 'Remote'}
                {job.experience_level && ` · ${job.experience_level}`}
              </div>
              {job.match_reasons && job.match_reasons.length > 0 && (
                <div style={{ marginTop: '4px' }}>
                  <MatchBadge reason={job.match_reasons} maxBadges={2} />
                </div>
              )}
            </div>
            <MatchScoreRing score={job.trajectory_score * 10} size={44} />
          </Link>
        ))}
      </div>
    </div>
  );
}
