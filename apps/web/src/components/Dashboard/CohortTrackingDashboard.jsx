import React, { useState, useEffect, useCallback } from 'react';
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Legend,
} from 'recharts';
import { getCohortTracking } from '../../api/dashboard';
import logger from '../../utils/logger';

/**
 * Feature H5: Cohort Tracking Dashboard
 * Wave 3, Feature 13 of the SQL Features Playbook
 *
 * Shows cohort tracking data by graduation year and department.
 */

export default function CohortTrackingDashboard() {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);

  const fetchCohorts = useCallback(async () => {
    setLoading(true);
    try {
      const result = await getCohortTracking();
      setData(result);
    } catch (err) {
      logger.error('[CohortTrackingDashboard] Error:', err);
      setData(null);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchCohorts();
  }, [fetchCohorts]);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <div className="skeleton-line" style={{ width: '50%', height: '16px', marginBottom: '16px' }} />
        <div style={{ height: '250px', background: '#f9fafb', borderRadius: '8px' }} />
      </div>
    );
  }

  const cohorts = data?.cohorts || [];

  if (cohorts.length === 0) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          Cohort Tracking
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          No cohort data available yet.
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            Cohort tracking data will appear here once student batch data is recorded.
          </div>
        </div>
      </div>
    );
  }

  // Group by graduation year for chart
  const byYear = cohorts.reduce((acc, c) => {
    const year = c.graduation_year;
    if (!acc[year]) {
      acc[year] = { year, total: 0, employed: 0, placed: 0, mentors: 0 };
    }
    acc[year].total += c.total_students;
    acc[year].employed += c.employed_count;
    acc[year].placed += c.placed_count;
    acc[year].mentors += c.active_mentors;
    return acc;
  }, {});

  const chartData = Object.values(byYear).sort((a, b) => a.year - b.year);

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '16px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
          Cohort Tracking
        </h3>
        <span style={{ fontSize: '12px', color: '#6b7280' }}>
          {cohorts.length} cohorts
        </span>
      </div>

      {/* Chart: Employment vs Placement by year */}
      <ResponsiveContainer width="100%" height={250}>
        <BarChart data={chartData} margin={{ left: 0, right: 10, top: 0, bottom: 0 }}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
          <XAxis dataKey="year" tick={{ fontSize: 12, fill: '#6b7280' }} />
          <YAxis tick={{ fontSize: 12, fill: '#6b7280' }} />
          <Tooltip contentStyle={{ borderRadius: '8px', border: '1px solid #e5e7eb', fontSize: '13px' }} />
          <Legend wrapperStyle={{ fontSize: '12px' }} />
          <Bar dataKey="total" name="Total" fill="#64748b" radius={[4, 4, 0, 0]} barSize={24} />
          <Bar dataKey="employed" name="Employed" fill="#475569" radius={[4, 4, 0, 0]} barSize={24} />
          <Bar dataKey="placed" name="Placed" fill="#475569" radius={[4, 4, 0, 0]} barSize={24} />
        </BarChart>
      </ResponsiveContainer>

      {/* Table: Department breakdown */}
      <div style={{ marginTop: '16px', overflowX: 'auto' }}>
        <table style={{ width: '100%', fontSize: '12px', borderCollapse: 'collapse' }}>
          <thead>
            <tr style={{ borderBottom: '2px solid #e5e7eb', textAlign: 'left' }}>
              <th style={{ padding: '8px 6px', fontWeight: 600, color: '#374151' }}>Year</th>
              <th style={{ padding: '8px 6px', fontWeight: 600, color: '#374151' }}>Dept</th>
              <th style={{ padding: '8px 6px', textAlign: 'right', fontWeight: 600, color: '#374151' }}>Total</th>
              <th style={{ padding: '8px 6px', textAlign: 'right', fontWeight: 600, color: '#374151' }}>Employed</th>
              <th style={{ padding: '8px 6px', textAlign: 'right', fontWeight: 600, color: '#374151' }}>Rate</th>
              <th style={{ padding: '8px 6px', textAlign: 'right', fontWeight: 600, color: '#374151' }}>LinkedIn</th>
              <th style={{ padding: '8px 6px', textAlign: 'right', fontWeight: 600, color: '#374151' }}>Mentors</th>
            </tr>
          </thead>
          <tbody>
            {cohorts.slice(0, 15).map((c, i) => (
              <tr key={i} style={{ borderBottom: '1px solid #f3f4f6' }}>
                <td style={{ padding: '8px 6px', color: '#111827', fontWeight: 600 }}>{c.graduation_year}</td>
                <td style={{ padding: '8px 6px', color: '#6b7280' }}>{c.department || '—'}</td>
                <td style={{ padding: '8px 6px', textAlign: 'right', color: '#374151' }}>{c.total_students}</td>
                <td style={{ padding: '8px 6px', textAlign: 'right', color: '#475569', fontWeight: 600 }}>{c.employed_count}</td>
                <td style={{ padding: '8px 6px', textAlign: 'right' }}>
                  <span style={{
                    padding: '2px 6px', borderRadius: '8px', fontSize: '11px', fontWeight: 600,
                    background: c.employment_rate_pct >= 60 ? '#f1f5f9' : c.employment_rate_pct >= 30 ? '#f1f5f9' : '#f1f5f9',
                    color: c.employment_rate_pct >= 60 ? '#334155' : c.employment_rate_pct >= 30 ? '#475569' : '#475569',
                  }}>
                    {c.employment_rate_pct}%
                  </span>
                </td>
                <td style={{ padding: '8px 6px', textAlign: 'right', color: '#6b7280' }}>{c.linkedin_rate_pct}%</td>
                <td style={{ padding: '8px 6px', textAlign: 'right', color: '#6b7280' }}>{c.active_mentors}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
