import React, { useState, useEffect, useCallback } from 'react';
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Cell,
} from 'recharts';
import { getMentorshipEffectivenessReport } from '../../api/dashboard';
import logger from '../../utils/logger';

/**
 * Feature H6: Mentorship Effectiveness Report
 * Wave 4, Feature 19 of the SQL Features Playbook
 *
 * Shows mentorship program effectiveness metrics.
 */

export default function MentorshipEffectivenessReport() {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);

  const fetchReport = useCallback(async () => {
    setLoading(true);
    try {
      const result = await getMentorshipEffectivenessReport();
      setData(result);
    } catch (err) {
      logger.error('[MentorshipEffectivenessReport] Error:', err);
      setData(null);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchReport();
  }, [fetchReport]);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <div className="skeleton-line" style={{ width: '50%', height: '16px', marginBottom: '16px' }} />
        <div style={{ height: '250px', background: '#f9fafb', borderRadius: '8px' }} />
      </div>
    );
  }

  const mentors = data?.mentors || [];
  const summary = data?.program_summary || {};

  if (mentors.length === 0) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          Mentorship Effectiveness
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          No mentorship data available yet.
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            Effectiveness metrics will appear here once mentorship sessions are completed.
          </div>
        </div>
      </div>
    );
  }

  const chartData = mentors.slice(0, 10).map((m) => ({
    name: (m.mentor_name || 'Unknown').split(' ')[0],
    score: m.effectiveness_score || 0,
    fullName: m.mentor_name,
  }));

  const getScoreColor = (score) => {
    if (score >= 70) return '#475569';
    if (score >= 40) return '#475569';
    return '#475569';
  };

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '16px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
          Mentorship Effectiveness
        </h3>
        <span style={{ fontSize: '12px', color: '#6b7280' }}>
          {summary.total_mentors || 0} mentors · {summary.total_mentees || 0} mentees
        </span>
      </div>

      {/* Program summary */}
      <div style={{
        display: 'grid',
        gridTemplateColumns: 'repeat(auto-fit, minmax(100px, 1fr))',
        gap: '12px',
        marginBottom: '16px',
      }}>
        <div style={{ padding: '10px', background: '#f1f5f9', borderRadius: '8px', textAlign: 'center' }}>
          <div style={{ fontSize: '18px', fontWeight: 800, color: '#475569' }}>{summary.overall_completion_rate || 0}%</div>
          <div style={{ fontSize: '11px', color: '#334155' }}>Completion</div>
        </div>
        <div style={{ padding: '10px', background: '#f1f5f9', borderRadius: '8px', textAlign: 'center' }}>
          <div style={{ fontSize: '18px', fontWeight: 800, color: '#475569' }}>{summary.overall_placement_rate || 0}%</div>
          <div style={{ fontSize: '11px', color: '#475569' }}>Mentee Placement</div>
        </div>
        <div style={{ padding: '10px', background: '#f3f4f6', borderRadius: '8px', textAlign: 'center' }}>
          <div style={{ fontSize: '18px', fontWeight: 800, color: '#475569' }}>{summary.avg_duration_days || 0}</div>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Avg Days</div>
        </div>
        <div style={{ padding: '10px', background: '#f1f5f9', borderRadius: '8px', textAlign: 'center' }}>
          <div style={{ fontSize: '18px', fontWeight: 800, color: '#475569' }}>{summary.overall_effectiveness || 0}</div>
          <div style={{ fontSize: '11px', color: '#475569' }}>Effectiveness</div>
        </div>
      </div>

      {/* Top mentors chart */}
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
