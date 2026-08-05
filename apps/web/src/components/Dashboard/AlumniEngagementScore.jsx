import React, { useState, useEffect, useCallback } from 'react';
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Cell,
} from 'recharts';
import { getAlumniEngagementScores } from '../../api/dashboard';
import logger from '../../utils/logger';

/**
 * Feature H3: Alumni Engagement Score
 * Wave 3, Feature 12 of the SQL Features Playbook
 *
 * Shows engagement scores for alumni based on connections, mentorship,
 * job sharing, events, and profile completeness.
 */

const SCORE_COLORS = [
  { min: 50, color: '#475569', label: 'Highly engaged' },
  { min: 20, color: '#475569', label: 'Moderately engaged' },
  { min: 0,  color: '#475569', label: 'Low engagement' },
];

function getScoreColor(score) {
  return (SCORE_COLORS.find((s) => score >= s.min) || SCORE_COLORS[SCORE_COLORS.length - 1]).color;
}

export default function AlumniEngagementScore({ academicYear }) {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);

  const fetchEngagement = useCallback(async () => {
    setLoading(true);
    try {
      const result = await getAlumniEngagementScores(academicYear);
      setData(result);
    } catch (err) {
      logger.error('[AlumniEngagementScore] Error:', err);
      setData(null);
    } finally {
      setLoading(false);
    }
  }, [academicYear]);

  useEffect(() => {
    fetchEngagement();
  }, [fetchEngagement]);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <div className="skeleton-line" style={{ width: '50%', height: '16px', marginBottom: '16px' }} />
        <div style={{ height: '250px', background: '#f9fafb', borderRadius: '8px' }} />
      </div>
    );
  }

  const items = data?.items || [];
  const summary = data?.summary || {};

  if (items.length === 0) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          Alumni Engagement
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          No alumni engagement data available yet.
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            Engagement metrics will populate as alumni interact with the platform.
          </div>
        </div>
      </div>
    );
  }

  const chartData = items.slice(0, 10).map((item) => ({
    name: (item.full_name || 'Unknown').split(' ')[0],
    score: item.engagement_score || 0,
    fullName: item.full_name,
  }));

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '16px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
          Alumni Engagement
        </h3>
        <span style={{ fontSize: '12px', color: '#6b7280' }}>
          Avg: {summary.avg_engagement || 0} · {summary.total_alumni || 0} alumni
        </span>
      </div>

      {/* Summary stats */}
      <div style={{
        display: 'grid',
        gridTemplateColumns: 'repeat(3, 1fr)',
        gap: '12px',
        marginBottom: '16px',
      }}>
        <div style={{ padding: '10px', background: '#f1f5f9', borderRadius: '8px', textAlign: 'center' }}>
          <div style={{ fontSize: '20px', fontWeight: 800, color: '#475569' }}>
            {summary.highly_engaged || 0}
          </div>
          <div style={{ fontSize: '11px', color: '#334155' }}>Highly engaged</div>
        </div>
        <div style={{ padding: '10px', background: '#f8fafc', borderRadius: '8px', textAlign: 'center' }}>
          <div style={{ fontSize: '20px', fontWeight: 800, color: '#475569' }}>
            {summary.moderately_engaged || 0}
          </div>
          <div style={{ fontSize: '11px', color: '#475569' }}>Moderate</div>
        </div>
        <div style={{ padding: '10px', background: '#f1f5f9', borderRadius: '8px', textAlign: 'center' }}>
          <div style={{ fontSize: '20px', fontWeight: 800, color: '#475569' }}>
            {summary.low_engagement || 0}
          </div>
          <div style={{ fontSize: '11px', color: '#475569' }}>Low</div>
        </div>
      </div>

      {/* Top engaged alumni chart */}
      <ResponsiveContainer width="100%" height={250}>
        <BarChart data={chartData} margin={{ left: 0, right: 10, top: 0, bottom: 0 }}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
          <XAxis dataKey="name" tick={{ fontSize: 11, fill: '#6b7280' }} />
          <YAxis tick={{ fontSize: 12, fill: '#6b7280' }} />
          <Tooltip
            contentStyle={{ borderRadius: '8px', border: '1px solid #e5e7eb', fontSize: '13px' }}
            formatter={(value, name, props) => [value, props.payload.fullName]}
          />
          <Bar dataKey="score" radius={[4, 4, 0, 0]} barSize={28}>
            {chartData.map((entry, i) => (
              <Cell key={i} fill={getScoreColor(entry.score)} />
            ))}
          </Bar>
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
}
