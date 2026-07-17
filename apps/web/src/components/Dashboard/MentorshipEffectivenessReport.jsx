import React, { useState, useEffect, useCallback } from 'react';
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Cell,
} from 'recharts';
import { supabase } from '../../utils/supabase';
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
      const { data: result, error } = await supabase.rpc('get_mentorship_effectiveness_report', {});
      if (error) throw error;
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
    if (score >= 70) return '#16a34a';
    if (score >= 40) return '#d97706';
    return '#dc2626';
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
        <div style={{ padding: '10px', background: '#dcfce7', borderRadius: '8px', textAlign: 'center' }}>
          <div style={{ fontSize: '18px', fontWeight: 800, color: '#16a34a' }}>{summary.overall_completion_rate || 0}%</div>
          <div style={{ fontSize: '11px', color: '#15803d' }}>Completion</div>
        </div>
        <div style={{ padding: '10px', background: '#eff6ff', borderRadius: '8px', textAlign: 'center' }}>
          <div style={{ fontSize: '18px', fontWeight: 800, color: '#2563eb' }}>{summary.overall_placement_rate || 0}%</div>
          <div style={{ fontSize: '11px', color: '#2563eb' }}>Mentee Placement</div>
        </div>
        <div style={{ padding: '10px', background: '#f3f4f6', borderRadius: '8px', textAlign: 'center' }}>
          <div style={{ fontSize: '18px', fontWeight: 800, color: '#8b5cf6' }}>{summary.avg_duration_days || 0}</div>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Avg Days</div>
        </div>
        <div style={{ padding: '10px', background: '#fef3c7', borderRadius: '8px', textAlign: 'center' }}>
          <div style={{ fontSize: '18px', fontWeight: 800, color: '#d97706' }}>{summary.overall_effectiveness || 0}</div>
          <div style={{ fontSize: '11px', color: '#d97706' }}>Effectiveness</div>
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
