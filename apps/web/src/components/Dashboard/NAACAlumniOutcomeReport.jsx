import React, { useState, useEffect, useCallback } from 'react';
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Legend,
} from 'recharts';
import { getNAACAlumniOutcomeReport } from '../../api/dashboard';
import logger from '../../utils/logger';
import useDataActionGuard from '../../hooks/useDataActionGuard';

/**
 * Feature M2: NAAC Alumni Outcome Report
 * Wave 4, Feature 18 of the SQL Features Playbook
 *
 * Shows NAAC accreditation alumni outcome data.
 */

export default function NAACAlumniOutcomeReport({ academicYear }) {
  const { canExport, blockReason } = useDataActionGuard();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(false);

  const fetchReport = useCallback(async () => {
    setLoading(true);
    setError(false);
    try {
      const result = await getNAACAlumniOutcomeReport(academicYear);
      setData(result);
    } catch (err) {
      logger.error('[NAACAlumniOutcomeReport] Error:', err);
      setData(null);
      setError(true);
    } finally {
      setLoading(false);
    }
  }, [academicYear]);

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

  const cohorts = data?.cohorts || [];
  const summary = data?.summary || {};

  if (error) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          NAAC Alumni Outcome Report
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          <div style={{ fontSize: '14px', fontWeight: 500, marginBottom: '4px' }}>
            Could not load NAAC data
          </div>
          <button onClick={fetchReport} style={{ fontSize: '13px', fontWeight: 600, color: '#475569', textDecoration: 'underline' }}>
            Retry
          </button>
        </div>
      </div>
    );
  }

  if (cohorts.length === 0) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          NAAC Alumni Outcome Report
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          No NAAC data available for this period.
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            NAAC metrics will populate once alumni outcome data is recorded for this academic year.
          </div>
        </div>
      </div>
    );
  }

  const chartData = cohorts.map((c) => ({
    year: c.graduation_year,
    employed: c.employed,
    linkedin: c.linkedin_connected,
    mentors: c.alumni_as_mentors,
    events: c.event_participants,
  }));

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '16px' }}>
        <div>
          <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
            NAAC Alumni Outcome Report
          </h3>
          <p style={{ fontSize: '12px', color: '#6b7280', margin: '2px 0 0' }}>
            Report Year: {data.report_year}
          </p>
        </div>
        <button
          disabled={!canExport}
          title={!canExport ? blockReason : ''}
          onClick={canExport ? () => {
            const csv = [
              'Graduation Year,Total Alumni,Employed,Employment Rate,LinkedIn,LinkedIn Rate,Mentors,Event Participants,Job Contributors,Industries,Locations,Engagement Score',
              ...cohorts.map((c) =>
                `${c.graduation_year},${c.total_alumni},${c.employed},${c.employment_rate}%,${c.linkedin_connected},${c.linkedin_rate}%,${c.alumni_as_mentors},${c.event_participants},${c.job_contributors},${c.unique_industries},${c.unique_locations},${c.engagement_score}`
              ),
            ].join('\n');
            const blob = new Blob([csv], { type: 'text/csv' });
            const url = URL.createObjectURL(blob);
            const a = document.createElement('a');
            a.href = url;
            a.download = `naac_alumni_outcome_${data.report_year}.csv`;
            a.click();
            URL.revokeObjectURL(url);
          } : undefined}
          style={{
            padding: '6px 12px', fontSize: '12px', fontWeight: 600,
            background: '#475569', color: '#fff', border: 'none',
            borderRadius: '6px',
            opacity: canExport ? 1 : 0.5,
            cursor: canExport ? 'pointer' : 'not-allowed',
          }}
        >
          Export CSV
        </button>
      </div>

      {/* Summary stats */}
      <div style={{
        display: 'grid',
        gridTemplateColumns: 'repeat(auto-fit, minmax(120px, 1fr))',
        gap: '12px',
        marginBottom: '16px',
      }}>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Total Alumni</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#64748b' }}>{summary.total_alumni || 0}</div>
        </div>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Employment Rate</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#475569' }}>{summary.overall_employment_rate || 0}%</div>
        </div>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>LinkedIn Rate</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#475569' }}>{summary.overall_linkedin_rate || 0}%</div>
        </div>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Mentors</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#475569' }}>{summary.total_mentors || 0}</div>
        </div>
      </div>

      {/* Chart */}
      <ResponsiveContainer width="100%" height={250}>
        <BarChart data={chartData} margin={{ left: 0, right: 10, top: 0, bottom: 0 }}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
          <XAxis dataKey="year" tick={{ fontSize: 12, fill: '#6b7280' }} />
          <YAxis tick={{ fontSize: 12, fill: '#6b7280' }} />
          <Tooltip contentStyle={{ borderRadius: '8px', border: '1px solid #e5e7eb', fontSize: '13px' }} />
          <Legend wrapperStyle={{ fontSize: '12px' }} />
          <Bar dataKey="employed" name="Employed" fill="#475569" radius={[4, 4, 0, 0]} barSize={20} />
          <Bar dataKey="linkedin" name="LinkedIn" fill="#475569" radius={[4, 4, 0, 0]} barSize={20} />
          <Bar dataKey="mentors" name="Mentors" fill="#475569" radius={[4, 4, 0, 0]} barSize={20} />
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
}
