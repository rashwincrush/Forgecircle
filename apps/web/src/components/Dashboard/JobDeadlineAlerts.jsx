import React, { useState, useEffect, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { getJobDeadlineAlerts } from '../../api/dashboard';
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
  critical: { color: 'var(--fc-error)', bg: 'var(--fc-error-soft)', border: 'var(--fc-border)', label: 'Critical' },
  urgent:   { color: 'var(--fc-accent)', bg: 'var(--fc-surface-soft)', border: 'var(--fc-border)', label: 'Urgent' },
  warning:  { color: 'var(--fc-primary)', bg: 'var(--fc-surface-soft)', border: 'var(--fc-border)', label: 'Closing soon' },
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
  const [error, setError] = useState(null);

  const fetchAlerts = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    setError(null);
    try {
      const result = await getJobDeadlineAlerts(user.id);
      setData(result);
    } catch (err) {
      logger.error('[JobDeadlineAlerts] Error:', err);
      setError(err);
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
      <div className="v3-card" style={{ padding: '20px' }} role="status" aria-live="polite">
        <div className="skeleton-line" style={{ width: '40%', height: '16px', marginBottom: '12px' }} aria-hidden="true" />
        <div className="skeleton-line" style={{ width: '100%', height: '50px' }} aria-hidden="true" />
      </div>
    );
  }

  if (error) {
    return (
      <div className="v3-card" style={{ padding: '20px' }} role="alert">
        <h3 className="v3-card-title" style={{ fontSize: '16px', marginBottom: '8px' }}>
          <span style={{ fontSize: '18px' }}>⏰</span> Closing soon
        </h3>
        <p style={{ fontSize: '13px', color: '#6b7280', marginBottom: '8px' }}>
          Unable to load deadline alerts right now.
        </p>
        <button
          onClick={fetchAlerts}
          aria-label="Retry loading job deadline alerts"
          style={{ fontSize: '13px', fontWeight: 600, color: '#2563eb', background: 'none', border: 'none', cursor: 'pointer' }}
        >
          Retry
        </button>
      </div>
    );
  }

  const alerts = data?.items || [];

  if (alerts.length === 0) {
    return null; // No urgent deadlines — clean dashboard, intentional design
  }

  return (
    <div className="v3-card" style={{ padding: '20px', border: '1px solid var(--fc-border)', background: 'var(--fc-surface-soft)', minWidth: 0 }}>
      <div className="v3-card-header flex flex-col sm:flex-row sm:items-center sm:justify-between" style={{ marginBottom: '12px', gap: '4px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px', display: 'flex', alignItems: 'center', gap: '6px' }}>
          <span style={{ fontSize: '18px' }}>⏰</span>
          Closing soon
        </h3>
        <span style={{ fontSize: '12px', color: 'var(--fc-text-muted)' }}>
          {alerts.length} {alerts.length === 1 ? 'job' : 'jobs'} need your attention
        </span>
      </div>

      <div className="flex flex-col gap-2">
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
                minWidth: 0,
              }}
              onMouseEnter={(e) => { e.currentTarget.style.transform = 'translateY(-1px)'; }}
              onMouseLeave={(e) => { e.currentTarget.style.transform = 'translateY(0)'; }}
            >
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{
                  fontSize: '14px', fontWeight: 600, color: 'var(--fc-text-heading)',
                  whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis',
                }}>
                  {alert.title}
                </div>
                <div style={{ fontSize: '12px', color: 'var(--fc-text-muted)' }}>
                  {alert.company_name || 'Company'} · {alert.location || 'Remote'}
                </div>
              </div>
              <div style={{ textAlign: 'right', flexShrink: 0, marginLeft: '8px', minWidth: 0 }}>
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
          className="block mt-3 text-[13px] font-semibold hover:underline"
          style={{
            color: 'var(--fc-accent)',
            textDecoration: 'none',
          }}
        >
          See all {alerts.length} closing soon →
        </Link>
      )}
    </div>
  );
}
