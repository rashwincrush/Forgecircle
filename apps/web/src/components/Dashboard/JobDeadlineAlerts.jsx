import React, { useState, useEffect, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';

/**
 * Feature I4: Job Deadline Alert
 * Wave 2, Feature 11 of the SQL Features Playbook
 *
 * Shows jobs with deadlines approaching within 48 hours.
 * Backed by pg_cron that runs daily and creates notifications.
 *
 * Design specs:
 * - @CopyClarityAuditor: "Closing soon" not "Deadline Alert"
 * - @ErrorStateAuditor: Color-coded urgency (critical/urgent/warning)
 * - @CTAActionClarityAuditor: "Apply now" CTA with countdown
 * - @PerformancePerception: Real-time countdown display
 * - @EmotionalComfort: Never panic-inducing, just helpful
 */

const URGENCY_STYLES = {
  critical: { color: '#dc2626', bg: '#fef2f2', border: '#fecaca', label: 'Critical' },
  urgent:   { color: '#d97706', bg: '#fffbeb', border: '#fde68a', label: 'Urgent' },
  warning:  { color: '#2563eb', bg: '#eff6ff', border: '#bfdbfe', label: 'Closing soon' },
};

function formatHoursRemaining(hours) {
  const h = Math.round(hours);
  if (h <= 1) return '< 1 hour';
  if (h < 24) return `${h} hours`;
  const days = Math.floor(h / 24);
  const remainingHours = h % 24;
  return remainingHours > 0 ? `${days}d ${remainingHours}h` : `${days} day${days > 1 ? 's' : ''}`;
}

export default function JobDeadlineAlerts() {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);

  const fetchAlerts = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    try {
      const { data: result, error } = await supabase.rpc('get_job_deadline_alerts', {
        p_user_id: user.id,
      });
      if (error) throw error;
      setData(result);
    } catch (err) {
      logger.error('[JobDeadlineAlerts] Error:', err);
      setData(null);
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    fetchAlerts();
    // Refresh every 5 minutes for live countdown
    const interval = setInterval(fetchAlerts, 5 * 60 * 1000);
    return () => clearInterval(interval);
  }, [fetchAlerts]);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <div className="skeleton-line" style={{ width: '40%', height: '16px', marginBottom: '12px' }} />
        <div className="skeleton-line" style={{ width: '100%', height: '50px' }} />
      </div>
    );
  }

  const alerts = data?.items || [];

  if (alerts.length === 0) {
    return null; // Don't show this widget if no alerts — clean dashboard
  }

  return (
    <div className="v3-card" style={{ padding: '20px', border: '1px solid #fde68a', background: '#fffbeb' }}>
      <div className="v3-card-header" style={{ marginBottom: '12px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', display: 'flex', alignItems: 'center', gap: '6px' }}>
          <span style={{ fontSize: '18px' }}>⏰</span>
          Closing soon
        </h3>
        <span style={{ fontSize: '12px', color: '#6b7280' }}>
          {alerts.length} {alerts.length === 1 ? 'job' : 'jobs'} need your attention
        </span>
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: '8px' }}>
        {alerts.slice(0, 3).map((alert) => {
          const style = URGENCY_STYLES[alert.urgency_level] || URGENCY_STYLES.warning;
          return (
            <Link
              key={alert.id}
              to={`/jobs/${alert.id}`}
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                padding: '10px 12px',
                borderRadius: '8px',
                border: `1px solid ${style.border}`,
                background: style.bg,
                textDecoration: 'none',
                color: 'inherit',
                transition: 'transform 0.15s',
              }}
              onMouseEnter={(e) => { e.currentTarget.style.transform = 'translateY(-1px)'; }}
              onMouseLeave={(e) => { e.currentTarget.style.transform = 'translateY(0)'; }}
            >
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{
                  fontSize: '14px', fontWeight: 600, color: '#111827',
                  whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis',
                }}>
                  {alert.title}
                </div>
                <div style={{ fontSize: '12px', color: '#6b7280' }}>
                  {alert.company_name || 'Company'} · {alert.location || 'Remote'}
                </div>
              </div>
              <div style={{ textAlign: 'right', flexShrink: 0, marginLeft: '8px' }}>
                <div style={{
                  fontSize: '13px', fontWeight: 700, color: style.color,
                }}>
                  {formatHoursRemaining(alert.hours_remaining)}
                </div>
                <div style={{
                  fontSize: '10px', fontWeight: 600, color: style.color,
                  textTransform: 'uppercase', letterSpacing: '0.5px',
                }}>
                  {style.label}
                </div>
              </div>
            </Link>
          );
        })}
      </div>

      {alerts.length > 3 && (
        <Link
          to="/jobs?filter=closing-soon"
          style={{
            display: 'block',
            marginTop: '12px',
            fontSize: '13px',
            fontWeight: 600,
            color: '#d97706',
            textDecoration: 'none',
          }}
        >
          See all {alerts.length} closing soon →
        </Link>
      )}
    </div>
  );
}
