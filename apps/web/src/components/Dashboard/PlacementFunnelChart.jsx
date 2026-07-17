import React, { useState, useEffect, useCallback } from 'react';
import PropTypes from 'prop-types';
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer,
  Cell, LabelList,
} from 'recharts';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

/**
 * Feature H1: Placement Funnel Chart
 * Wave 2, Feature 7 of the SQL Features Playbook
 *
 * Shows the placement funnel: Applied → Screening → Shortlisted →
 * Interviewed → Offered → Hired with conversion rates.
 *
 * Design specs from 20-persona council:
 * - @DashboardIntelligence: Funnel chart with stage labels and counts
 * - @CopyClarityAuditor: "Placement Funnel" not "Recruitment Pipeline"
 * - @VisualHierarchyAuditor: Color gradient from blue (top) to green (bottom)
 * - @PerformancePerception: Skeleton while loading, graceful empty state
 * - @MobilePWAReality: Responsive container
 */

const STAGE_COLORS = [
  '#3b82f6', // Applied - blue
  '#6366f1', // Screening - indigo
  '#8b5cf6', // Shortlisted - violet
  '#a855f7', // Interviewed - purple
  '#ec4899', // Offered - pink
  '#16a34a', // Hired - green
];

export default function PlacementFunnelChart({ academicYear, driveId }) {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);

  const fetchFunnel = useCallback(async () => {
    setLoading(true);
    try {
      const { data: result, error } = await supabase.rpc('get_placement_funnel', {
        p_academic_year: academicYear || null,
        p_drive_id: driveId || null,
      });
      if (error) throw error;
      setData(result);
    } catch (err) {
      logger.error('[PlacementFunnelChart] Error:', err);
      setData(null);
    } finally {
      setLoading(false);
    }
  }, [academicYear, driveId]);

  useEffect(() => {
    fetchFunnel();
  }, [fetchFunnel]);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <div className="skeleton-line" style={{ width: '40%', height: '16px', marginBottom: '16px' }} />
        <div style={{ height: '300px', background: '#f9fafb', borderRadius: '8px' }} />
      </div>
    );
  }

  if (!data || !data.funnel_stages || data.funnel_stages.length === 0) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          Placement Funnel
        </h3>
        <div style={{ textAlign: 'center', padding: '40px 20px', color: '#6b7280' }}>
          <div style={{ fontSize: '14px', fontWeight: 500, marginBottom: '4px' }}>
            No placement data yet
          </div>
          <div style={{ fontSize: '13px' }}>
            Create a placement drive and add jobs to see the funnel.
          </div>
        </div>
      </div>
    );
  }

  const stages = data.funnel_stages;
  const totals = data.totals || {};

  // Calculate drop-off between stages
  const chartData = stages.map((stage, i) => {
    const prevCount = i > 0 ? stages[i - 1].count : stage.count;
    const dropOff = i > 0 ? prevCount - stage.count : 0;
    const conversionPct = i > 0 && prevCount > 0
      ? Math.round((stage.count / prevCount) * 100)
      : 100;
    return {
      ...stage,
      dropOff,
      conversionPct,
    };
  });

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '16px' }}>
        <div>
          <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
            Placement Funnel
          </h3>
          {totals.drive_count > 0 && (
            <p style={{ fontSize: '12px', color: '#6b7280', margin: '2px 0 0' }}>
              {totals.drive_count} drives · {totals.job_count} jobs · {totals.total_applied} applications
            </p>
          )}
        </div>
        <div style={{ textAlign: 'right' }}>
          <div style={{ fontSize: '24px', fontWeight: 800, color: '#16a34a' }}>
            {totals.overall_conversion_pct || 0}%
          </div>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Overall conversion</div>
        </div>
      </div>

      {/* Funnel Bar Chart */}
      <ResponsiveContainer width="100%" height={300}>
        <BarChart data={chartData} layout="vertical" margin={{ left: 20, right: 40, top: 0, bottom: 0 }}>
          <CartesianGrid strokeDasharray="3 3" horizontal={false} stroke="#e5e7eb" />
          <XAxis type="number" tick={{ fontSize: 12, fill: '#6b7280' }} />
          <YAxis
            type="category"
            dataKey="stage"
            tick={{ fontSize: 12, fill: '#374151' }}
            width={90}
          />
          <Tooltip
            contentStyle={{
              borderRadius: '8px',
              border: '1px solid #e5e7eb',
              fontSize: '13px',
            }}
            formatter={(value, name, props) => {
              if (name === 'count') return [value, props.payload.label];
              return [value, name];
            }}
          />
          <Bar dataKey="count" radius={[0, 6, 6, 0]} barSize={28}>
            {chartData.map((entry, i) => (
              <Cell key={i} fill={STAGE_COLORS[i % STAGE_COLORS.length]} />
            ))}
            <LabelList
              dataKey="count"
              position="right"
              style={{ fontSize: '12px', fontWeight: 600, fill: '#374151' }}
            />
          </Bar>
        </BarChart>
      </ResponsiveContainer>

      {/* Conversion rates between stages */}
      <div style={{ marginTop: '16px', display: 'flex', flexWrap: 'wrap', gap: '8px' }}>
        {chartData.slice(1).map((stage, i) => (
          <div
            key={i}
            style={{
              display: 'flex',
              alignItems: 'center',
              gap: '4px',
              padding: '4px 10px',
              borderRadius: '12px',
              background: '#f3f4f6',
              fontSize: '11px',
              fontWeight: 600,
              color: stage.conversionPct >= 50 ? '#16a34a' : stage.conversionPct >= 25 ? '#d97706' : '#dc2626',
            }}
          >
            {chartData[i].stage} → {stage.stage}: {stage.conversionPct}%
          </div>
        ))}
      </div>

      {/* Summary stats */}
      <div style={{
        marginTop: '16px',
        display: 'grid',
        gridTemplateColumns: 'repeat(auto-fit, minmax(120px, 1fr))',
        gap: '12px',
      }}>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Offer Acceptance</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#2563eb' }}>
            {totals.offer_acceptance_pct || 0}%
          </div>
        </div>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Total Hired</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#16a34a' }}>
            {totals.total_hired || 0}
          </div>
        </div>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Rejected</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#dc2626' }}>
            {totals.total_rejected || 0}
          </div>
        </div>
        <div style={{ padding: '10px', background: '#f9fafb', borderRadius: '8px' }}>
          <div style={{ fontSize: '11px', color: '#6b7280' }}>Withdrawn</div>
          <div style={{ fontSize: '18px', fontWeight: 700, color: '#6b7280' }}>
            {totals.total_withdrawn || 0}
          </div>
        </div>
      </div>
    </div>
  );
}

PlacementFunnelChart.propTypes = {
  academicYear: PropTypes.string,
  driveId: PropTypes.string,
};
