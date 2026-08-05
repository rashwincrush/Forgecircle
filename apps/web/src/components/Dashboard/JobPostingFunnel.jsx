import React, { useState, useEffect } from 'react';
import PropTypes from 'prop-types';
import {
  FunnelChart, Funnel, LabelList, Tooltip, ResponsiveContainer, Cell,
} from 'recharts';
import { getJobPostingFunnel } from '../../api/dashboard';
import logger from '../../utils/logger';

/**
 * Feature H4: Job Posting Funnel
 * Wave 2, Feature 9 of the SQL Features Playbook
 *
 * Shows the application funnel for a selected job posting:
 * Submitted → Under Review → Shortlisted → Interviewing → Offered → Hired
 */

const STAGE_COLORS = ['#64748b', '#475569', '#475569', '#64748b', '#475569', '#475569'];

export default function JobPostingFunnel({ jobId }) {
  const [selectedJobId, setSelectedJobId] = useState(jobId || null);
  const [allJobs, setAllJobs] = useState([]);
  const [job, setJob] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(false);

  useEffect(() => {
    setSelectedJobId(jobId || null);
  }, [jobId]);

  useEffect(() => {
    let isMounted = true;
    async function fetchFunnel() {
      setLoading(true);
      setError(false);
      try {
        const result = await getJobPostingFunnel(selectedJobId);
        if (!isMounted) return;

        const jobs = result?.jobs || [];
        if (!selectedJobId) {
          setAllJobs(jobs);
        }
        setJob(jobs[0] || null);
      } catch (err) {
        if (!isMounted) return;
        logger.error('[JobPostingFunnel] Error:', err);
        if (!selectedJobId) setAllJobs([]);
        setJob(null);
        setError(true);
      } finally {
        if (isMounted) setLoading(false);
      }
    }
    fetchFunnel();
    return () => { isMounted = false; };
  }, [selectedJobId]);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <div className="skeleton-line" style={{ width: '40%', height: '16px', marginBottom: '16px' }} />
        <div style={{ height: '280px', background: '#f9fafb', borderRadius: '8px' }} />
      </div>
    );
  }

  if (error) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          Application Funnel
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          <div style={{ fontSize: '14px', fontWeight: 500, marginBottom: '4px' }}>
            Could not load application data
          </div>
          <div style={{ fontSize: '13px', marginBottom: '12px' }}>
            We couldn't fetch funnel data. Please try again.
          </div>
          <button onClick={() => setSelectedJobId(selectedJobId)} style={{ fontSize: '13px', fontWeight: 600, color: '#475569', textDecoration: 'underline' }}>
            Retry
          </button>
        </div>
      </div>
    );
  }

  if (!allJobs.length && !job) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          Application Funnel
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          <div style={{ fontSize: '14px', fontWeight: 500 }}>
            No application data yet
          </div>
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            Applications will appear here once candidates start applying to your job postings.
          </div>
        </div>
      </div>
    );
  }

  const funnelData = job?.funnel
    ? job.funnel.filter(stage => stage.count > 0).map((stage, i) => ({
        name: stage.stage,
        value: stage.count,
        fill: STAGE_COLORS[i % STAGE_COLORS.length],
      }))
    : [];

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '16px', alignItems: 'flex-start' }}>
        <div>
          <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
            Application Funnel
          </h3>
          {allJobs.length > 1 && (
            <select
              aria-label="Select job posting"
              value={selectedJobId || ''}
              onChange={(e) => setSelectedJobId(e.target.value || null)}
              style={{
                marginTop: '8px',
                padding: '6px 8px',
                fontSize: '13px',
                border: '1px solid #e5e7eb',
                borderRadius: '6px',
                background: '#fff',
                color: '#374151',
                minWidth: '240px',
              }}
            >
              {allJobs.map((j) => (
                <option key={j.job_id || j.id} value={j.job_id || j.id}>
                  {j.title} · {j.company_name || 'Company'}
                </option>
              ))}
            </select>
          )}
          {allJobs.length <= 1 && (
            <p style={{ fontSize: '12px', color: '#6b7280', margin: '2px 0 0' }}>
              {job?.title} · {job?.company_name || 'Company'}
            </p>
          )}
        </div>
        {job && (
          <div style={{ textAlign: 'right' }}>
            <div style={{ fontSize: '20px', fontWeight: 800, color: '#475569' }}>
              {job.conversion_rate_pct}%
            </div>
            <div style={{ fontSize: '11px', color: '#6b7280' }}>Conversion</div>
          </div>
        )}
      </div>

      {funnelData.length > 0 ? (
        <ResponsiveContainer width="100%" height={280}>
          <FunnelChart>
            <Tooltip
              contentStyle={{ borderRadius: '8px', border: '1px solid #e5e7eb', fontSize: '13px' }}
            />
            <Funnel
              dataKey="value"
              data={funnelData}
              isAnimationActive
            >
              {funnelData.map((entry, i) => (
                <Cell key={i} fill={entry.fill} />
              ))}
              <LabelList
                position="right"
                fill="#374151"
                stroke="none"
                dataKey="name"
                style={{ fontSize: '12px', fontWeight: 600 }}
              />
              <LabelList
                position="center"
                fill="#ffffff"
                stroke="none"
                dataKey="value"
                style={{ fontSize: '14px', fontWeight: 700 }}
              />
            </Funnel>
          </FunnelChart>
        </ResponsiveContainer>
      ) : (
        <div style={{ textAlign: 'center', padding: '40px', color: '#6b7280', fontSize: '13px' }}>
          No applications received yet for this job.
        </div>
      )}

      {job && (
        <div style={{
          marginTop: '16px',
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(100px, 1fr))',
          gap: '12px',
        }}>
          <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
            <div style={{ fontSize: '11px', color: '#6b7280' }}>Total Apps</div>
            <div style={{ fontSize: '18px', fontWeight: 700, color: '#64748b' }}>
              {job.total_applications}
            </div>
          </div>
          <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
            <div style={{ fontSize: '11px', color: '#6b7280' }}>Shortlisted</div>
            <div style={{ fontSize: '18px', fontWeight: 700, color: '#475569' }}>
              {job.shortlisted}
            </div>
          </div>
          <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
            <div style={{ fontSize: '11px', color: '#6b7280' }}>Hired</div>
            <div style={{ fontSize: '18px', fontWeight: 700, color: '#475569' }}>
              {job.hired}
            </div>
          </div>
          {job.avg_days_to_offer != null && (
            <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
              <div style={{ fontSize: '11px', color: '#6b7280' }}>Avg Days to Offer</div>
              <div style={{ fontSize: '18px', fontWeight: 700, color: '#475569' }}>
                {job.avg_days_to_offer}
              </div>
            </div>
          )}
        </div>
      )}
    </div>
  );
}

JobPostingFunnel.propTypes = {
  jobId: PropTypes.string,
};
