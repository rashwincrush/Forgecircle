import React, { useState, useEffect, useCallback } from 'react';
import PropTypes from 'prop-types';
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer,
} from 'recharts';
import { getDepartmentPlacementSummary } from '../../api/dashboard';
import logger from '../../utils/logger';

/**
 * Feature H2: Department-Wise Placement Report
 * Wave 2, Feature 8 of the SQL Features Playbook
 *
 * Shows placement stats grouped by department with placement rates.
 * Design specs:
 * - @DashboardIntelligence: Horizontal bar chart by department
 * - @CopyClarityAuditor: "Department Placement Report" not "Dept Stats"
 * - @VisualHierarchyAuditor: Sort by total applications descending
 * - @DataQualityComplainer: Show "Unspecified" for missing department
 */

const COLORS = ['#64748b', '#475569', '#475569', '#475569', '#475569', '#64748b', '#64748b'];
void COLORS;

export default function DepartmentPlacementReport({ academicYear }) {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(false);

  const fetchReport = useCallback(async () => {
    setLoading(true);
    setError(false);
    try {
      const result = await getDepartmentPlacementSummary(academicYear);
      setData(result);
    } catch (err) {
      logger.error('[DepartmentPlacementReport] Error:', err);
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

  if (error) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          Department Placement Report
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          <div style={{ fontSize: '14px', fontWeight: 500, marginBottom: '4px' }}>
            Could not load department data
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
          Department Placement Report
        </h3>
        <div style={{ textAlign: 'center', padding: '30px 20px', color: '#6b7280' }}>
          <div style={{ fontSize: '14px', fontWeight: 500 }}>
            No department-wise data available yet
          </div>
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            Department placement statistics will appear here once placement data is recorded.
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '16px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
          Department Placement Report
        </h3>
        <span style={{ fontSize: '12px', color: '#6b7280' }}>
          {departments.length} departments
        </span>
      </div>

      {/* Chart: Applications vs Hired by department */}
      <ResponsiveContainer width="100%" height={Math.max(200, departments.length * 50)}>
        <BarChart
          data={departments}
          layout="vertical"
          margin={{ left: 20, right: 20, top: 0, bottom: 0 }}
        >
          <CartesianGrid strokeDasharray="3 3" horizontal={false} stroke="#e5e7eb" />
          <XAxis type="number" tick={{ fontSize: 12, fill: '#6b7280' }} />
          <YAxis
            type="category"
            dataKey="department"
            tick={{ fontSize: 11, fill: '#374151' }}
            width={100}
          />
          <Tooltip
            contentStyle={{ borderRadius: '8px', border: '1px solid #e5e7eb', fontSize: '13px' }}
          />
          <Bar dataKey="total_applications" name="Applications" fill="#64748b" radius={[0, 4, 4, 0]} barSize={16} />
          <Bar dataKey="hired" name="Hired" fill="#475569" radius={[0, 4, 4, 0]} barSize={16} />
        </BarChart>
      </ResponsiveContainer>

      {/* Table: Department breakdown */}
      <div style={{ marginTop: '16px', overflowX: 'auto' }}>
        <table style={{ width: '100%', fontSize: '12px', borderCollapse: 'collapse' }}>
          <thead>
            <tr style={{ borderBottom: '2px solid #e5e7eb', textAlign: 'left' }}>
              <th style={{ padding: '8px 6px', fontWeight: 600, color: '#374151' }}>Department</th>
              <th style={{ padding: '8px 6px', textAlign: 'right', fontWeight: 600, color: '#374151' }}>Applied</th>
              <th style={{ padding: '8px 6px', textAlign: 'right', fontWeight: 600, color: '#374151' }}>Shortlisted</th>
              <th style={{ padding: '8px 6px', textAlign: 'right', fontWeight: 600, color: '#374151' }}>Hired</th>
              <th style={{ padding: '8px 6px', textAlign: 'right', fontWeight: 600, color: '#374151' }}>Rate</th>
            </tr>
          </thead>
          <tbody>
            {departments.map((dept, i) => (
              <tr key={i} style={{ borderBottom: '1px solid #f3f4f6' }}>
                <td style={{ padding: '8px 6px', color: '#111827', fontWeight: 500 }}>
                  {dept.department}
                </td>
                <td style={{ padding: '8px 6px', textAlign: 'right', color: '#6b7280' }}>
                  {dept.total_applications}
                </td>
                <td style={{ padding: '8px 6px', textAlign: 'right', color: '#6b7280' }}>
                  {dept.shortlisted}
                </td>
                <td style={{ padding: '8px 6px', textAlign: 'right', color: '#475569', fontWeight: 600 }}>
                  {dept.hired}
                </td>
                <td style={{ padding: '8px 6px', textAlign: 'right' }}>
                  <span style={{
                    padding: '2px 8px',
                    borderRadius: '10px',
                    fontSize: '11px',
                    fontWeight: 600,
                    background: dept.placement_rate_pct >= 30 ? '#f1f5f9' : dept.placement_rate_pct >= 15 ? '#f1f5f9' : '#f1f5f9',
                    color: dept.placement_rate_pct >= 30 ? '#334155' : dept.placement_rate_pct >= 15 ? '#475569' : '#475569',
                  }}>
                    {dept.placement_rate_pct}%
                  </span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

DepartmentPlacementReport.propTypes = {
  academicYear: PropTypes.string,
};
