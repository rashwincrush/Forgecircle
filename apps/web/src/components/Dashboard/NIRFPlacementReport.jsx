import React, { useState, useEffect, useCallback } from 'react';
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Legend,
} from 'recharts';
import { getNIRFPlacementReport } from '../../api/dashboard';
import logger from '../../utils/logger';
import useDataActionGuard from '../../hooks/useDataActionGuard';

/**
 * Feature M1: NIRF Placement Report
 * Wave 4, Feature 17 of the SQL Features Playbook
 *
 * Shows NIRF accreditation placement data by department.
 */

export default function NIRFPlacementReport({ academicYear }) {
  const { canExport, blockReason } = useDataActionGuard();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(false);

  const fetchReport = useCallback(async () => {
    setLoading(true);
    setError(false);
    try {
      const result = await getNIRFPlacementReport(academicYear);
      setData(result);
    } catch (err) {
      logger.error('[NIRFPlacementReport] Error:', err);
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

  const departments = data?.departments || [];
  const summary = data?.summary || {};

  if (error) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          NIRF Placement Report
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          <div style={{ fontSize: '14px', fontWeight: 500, marginBottom: '4px' }}>
            Could not load NIRF data
          </div>
          <button onClick={fetchReport} style={{ fontSize: '13px', fontWeight: 600, color: '#475569', textDecoration: 'underline' }}>
            Retry
          </button>
        </div>
      </div>
    );
  }

  if (departments.length === 0) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          NIRF Placement Report
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          No NIRF data available for this period.
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            NIRF placement data will appear here once placement outcomes are recorded for this period.
          </div>
        </div>
      </div>
    );
  }

  const chartData = departments.map((d) => ({
    name: (d.department || 'Unspecified').substring(0, 15),
    placed: d.total_placed,
    employed: d.total_employed,
    higherStudies: d.higher_studies_count,
  }));

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '16px' }}>
        <div>
          <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
            NIRF Placement Report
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
              'Department,Graduation Year,Total Graduated,Total Placed,Placement %,Employed,Employment %,Higher Studies',
              ...departments.map((d) =>
                `"${d.department}",${d.graduation_year},${d.total_graduated},${d.total_placed},${d.placement_percentage},${d.total_employed},${d.employment_percentage},${d.higher_studies_count}`
              ),
            ].join('\n');
            const blob = new Blob([csv], { type: 'text/csv' });
            const url = URL.createObjectURL(blob);
            const a = document.createElement('a');
            a.href = url;
            a.download = `nirf_placement_${data.report_year}.csv`;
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
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Total Graduated</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#64748b' }}>{summary.total_graduated || 0}</div>
        </div>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Total Placed</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#475569' }}>{summary.total_placed || 0}</div>
        </div>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Placement %</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#475569' }}>{summary.overall_placement_pct || 0}%</div>
        </div>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Higher Studies</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#475569' }}>{summary.total_higher_studies || 0}</div>
        </div>
      </div>

      {/* Chart */}
      <ResponsiveContainer width="100%" height={250}>
        <BarChart data={chartData} margin={{ left: 0, right: 10, top: 0, bottom: 0 }}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
          <XAxis dataKey="name" tick={{ fontSize: 11, fill: '#6b7280' }} />
          <YAxis tick={{ fontSize: 12, fill: '#6b7280' }} />
          <Tooltip contentStyle={{ borderRadius: '8px', border: '1px solid #e5e7eb', fontSize: '13px' }} />
          <Legend wrapperStyle={{ fontSize: '12px' }} />
          <Bar dataKey="placed" name="Placed" fill="#475569" radius={[4, 4, 0, 0]} barSize={20} />
          <Bar dataKey="employed" name="Employed" fill="#64748b" radius={[4, 4, 0, 0]} barSize={20} />
          <Bar dataKey="higherStudies" name="Higher Studies" fill="#475569" radius={[4, 4, 0, 0]} barSize={20} />
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
}
