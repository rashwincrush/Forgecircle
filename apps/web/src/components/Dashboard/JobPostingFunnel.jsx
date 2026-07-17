import React, { useState, useEffect, useCallback } from 'react';
import PropTypes from 'prop-types';
import {
  FunnelChart, Funnel, LabelList, Tooltip, ResponsiveContainer, Cell,
} from 'recharts';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

/**
 * Feature H4: Job Posting Funnel
 * Wave 2, Feature 9 of the SQL Features Playbook
 *
 * Shows the application funnel for a specific job posting:
 * Submitted → Under Review → Shortlisted → Interviewing → Offered → Hired
 *
 * Design specs:
 * - @DashboardIntelligence: Funnel chart with stage counts
 * - @CopyClarityAuditor: "Application Funnel" not "Job Posting Funnel"
 * - @VisualHierarchyAuditor: Gradient from blue to green
 * - @PerformancePerception: Show avg days to offer as a key metric
 */

const STAGE_COLORS = ['#3b82f6', '#6366f1', '#8b5cf6', '#a855f7', '#ec4899', '#16a34a'];

export default function JobPostingFunnel({ jobId }) {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);

  const fetchFunnel = useCallback(async () => {
    setLoading(true);
    try {
      const { data: result, error } = await supabase.rpc('get_job_posting_funnel', {
        p_job_id: jobId || null,
      });
      if (error) throw error;
      setData(result);
    } catch (err) {
      logger.error('[JobPostingFunnel] Error:', err);
      setData(null);
    } finally {
      setLoading(false);
    }
  }, [jobId]);

  useEffect(() => {
    fetchFunnel();
  }, [fetchFunnel]);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <div className="skeleton-line" style={{ width: '40%', height: '16px', marginBottom: '16px' }} />
        <div style={{ height: '280px', background: '#f9fafb', borderRadius: '8px' }} />
      </div>
    );
  }

  const jobs = data?.jobs || [];
  const job = jobs[0]; // Show first job if no specific jobId

  if (!job) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          Application Funnel
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          <div style={{ fontSize: '14px', fontWeight: 500 }}>
            No application data yet
          </div>
        </div>
      </div>
    );
  }

  // Filter out stages with 0 count for cleaner visualization
  const funnelData = job.funnel.filter(stage => stage.count > 0).map((stage, i) => ({
    name: stage.stage,
    value: stage.count,
    fill: STAGE_COLORS[i % STAGE_COLORS.length],
  }));

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '16px' }}>
        <div>
          <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
            Application Funnel
          </h3>
          <p style={{ fontSize: '12px', color: '#6b7280', margin: '2px 0 0' }}>
            {job.title} · {job.company_name || 'Company'}
          </p>
        </div>
        <div style={{ textAlign: 'right' }}>
          <div style={{ fontSize: '20px', fontWeight: 800, color: '#16a34a' }}>
            {job.conversion_rate_pct}%
          </div>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Conversion</div>
        </div>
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

      {/* Key metrics */}
      <div style={{
        marginTop: '16px',
        display: 'grid',
        gridTemplateColumns: 'repeat(auto-fit, minmax(100px, 1fr))',
        gap: '12px',
      }}>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Total Apps</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#3b82f6' }}>
            {job.total_applications}
          </div>
        </div>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Shortlisted</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#8b5cf6' }}>
            {job.shortlisted}
          </div>
        </div>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Hired</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#16a34a' }}>
            {job.hired}
          </div>
        </div>
        {job.avg_days_to_offer != null && (
          <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
            <div style={{ fontSize: '11px', color: '#6b7280' }}>Avg Days to Offer</div>
            <div style={{ fontSize: '18px', fontWeight: 700, color: '#d97706' }}>
              {job.avg_days_to_offer}
            </div>
          </div>
        )}
      </div>
    </div>
  );
}

JobPostingFunnel.propTypes = {
  jobId: PropTypes.string,
};
